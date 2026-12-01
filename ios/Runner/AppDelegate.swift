import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VidGlassMedia") {
      MediaChannel.register(messenger: registrar.messenger())
    }
  }
}

/// Lossless remux of one video + one audio file (AVFoundation passthrough, no re-encoding).
final class MediaChannel {
  private static let channelName = "app.vidglass/media"

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "mux" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let args = call.arguments as? [String: Any],
        let video = args["video"] as? String,
        let audio = args["audio"] as? String,
        let output = args["output"] as? String
      else {
        result(FlutterError(code: "bad_args", message: "video, audio and output are required", details: nil))
        return
      }
      Task.detached(priority: .userInitiated) {
        do {
          try await mux(videoPath: video, audioPath: audio, outputPath: output)
          DispatchQueue.main.async { result(nil) }
        } catch {
          try? FileManager.default.removeItem(atPath: output)
          DispatchQueue.main.async {
            result(FlutterError(code: "mux_failed", message: "Muxing failed", details: nil))
          }
        }
      }
    }
  }

  private enum MuxError: Error {
    case missingTrack
    case exportUnavailable
    case exportFailed
  }

  private static func mux(videoPath: String, audioPath: String, outputPath: String) async throws {
    let videoAsset = AVURLAsset(url: URL(fileURLWithPath: videoPath))
    let audioAsset = AVURLAsset(url: URL(fileURLWithPath: audioPath))

    guard
      let videoTrack = try await videoAsset.loadTracks(withMediaType: .video).first,
      let audioTrack = try await audioAsset.loadTracks(withMediaType: .audio).first
    else { throw MuxError.missingTrack }

    let videoDuration = try await videoAsset.load(.duration)
    let audioDuration = try await audioAsset.load(.duration)

    let composition = AVMutableComposition()
    guard
      let compVideo = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
      let compAudio = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw MuxError.exportUnavailable }

    try compVideo.insertTimeRange(CMTimeRange(start: .zero, duration: videoDuration), of: videoTrack, at: .zero)
    try compAudio.insertTimeRange(CMTimeRange(start: .zero, duration: audioDuration), of: audioTrack, at: .zero)
    compVideo.preferredTransform = try await videoTrack.load(.preferredTransform)

    guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough) else {
      throw MuxError.exportUnavailable
    }

    let outputURL = URL(fileURLWithPath: outputPath)
    // The storage layer pre-creates an empty file; the exporter requires a free path.
    try? FileManager.default.removeItem(at: outputURL)

    session.outputURL = outputURL
    session.outputFileType = outputPath.lowercased().hasSuffix(".mov") ? .mov : .mp4
    session.shouldOptimizeForNetworkUse = true

    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
      session.exportAsynchronously {
        if session.status == .completed {
          continuation.resume()
        } else {
          continuation.resume(throwing: session.error ?? MuxError.exportFailed)
        }
      }
    }
  }
}