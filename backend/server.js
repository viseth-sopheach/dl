const express = require('express');
const cors = require('cors');
const ytdl = require('ytdl-core');
const { exec } = require('child_process');
const path = require('path');
const fs = require('fs');
const util = require('util');

const execPromise = util.promisify(exec);

// Path to yt-dlp executable (adjust if needed)
const YT_DLP_PATH = process.env.YT_DLP_PATH || 'yt-dlp'; // Use 'yt-dlp' if in PATH, or specify full path like 'D:\\download\\backend\\yt-dlp.exe'
const app = express();
const PORT = 3000;

// Middleware
app.use(cors());
app.use(express.json());

// Ensure downloads directory exists
const downloadsDir = path.join(__dirname, 'downloads');
if (!fs.existsSync(downloadsDir)) {
  fs.mkdirSync(downloadsDir);
}

// Clean old files periodically (every 30 minutes)
setInterval(() => {
  const files = fs.readdirSync(downloadsDir);
  const now = Date.now();
  files.forEach(file => {
    const filePath = path.join(downloadsDir, file);
    const stats = fs.statSync(filePath);
    const age = now - stats.mtimeMs;
    if (age > 30 * 60 * 1000) { // 30 minutes
      fs.unlinkSync(filePath);
    }
  });
}, 30 * 60 * 1000);

// Detect platform from URL
function detectPlatform(url) {
  if (url.includes('youtube.com') || url.includes('youtu.be')) {
    return 'youtube';
  } else if (url.includes('facebook.com') || url.includes('fb.watch')) {
    return 'facebook';
  } else if (url.includes('tiktok.com')) {
    return 'tiktok';
  }
  return null;
}

// Get video info
app.post('/api/info', async (req, res) => {
  try {
    const { url } = req.body;
    
    if (!url) {
      return res.status(400).json({ error: 'URL is required' });
    }

    const platform = detectPlatform(url);
    
    if (!platform) {
      return res.status(400).json({ error: 'Unsupported platform' });
    }

    if (platform === 'youtube') {
      const info = await ytdl.getInfo(url);
      res.json({
        title: info.videoDetails.title,
        thumbnail: info.videoDetails.thumbnails[0].url,
        duration: info.videoDetails.lengthSeconds,
        platform: 'youtube'
      });
    } else {
      // For Facebook and TikTok, use yt-dlp to get info
      const { stdout } = await execPromise(`yt-dlp --dump-json "${url}"`);
      const info = JSON.parse(stdout);
      res.json({
        title: info.title || 'Video',
        thumbnail: info.thumbnail || '',
        duration: info.duration || 0,
        platform
      });
    }
  } catch (error) {
    console.error('Error getting video info:', error);
    res.status(500).json({ error: 'Failed to get video information' });
  }
});

// Download video
app.post('/api/download', async (req, res) => {
  try {
    const { url } = req.body;
    
    if (!url) {
      return res.status(400).json({ error: 'URL is required' });
    }

    const platform = detectPlatform(url);
    
    if (!platform) {
      return res.status(400).json({ error: 'Unsupported platform' });
    }

    const timestamp = Date.now();
    const filename = `video_${timestamp}.mp4`;
    const filepath = path.join(downloadsDir, filename);

    if (platform === 'youtube') {
      // YouTube download using ytdl-core
      const stream = ytdl(url, {
        quality: 'highest',
        filter: 'videoandaudio'
      });

      stream.pipe(fs.createWriteStream(filepath));

      stream.on('end', () => {
        res.json({
          success: true,
          filename,
          downloadUrl: `/api/file/${filename}`
        });
      });

      stream.on('error', (err) => {
        console.error('YouTube download error:', err);
        res.status(500).json({ error: 'Download failed' });
      });
    } else {
      // Facebook and TikTok download using yt-dlp
      const command = `yt-dlp -f "best[ext=mp4]" -o "${filepath}" "${url}"`;
      
      await execPromise(command);
      
      if (fs.existsSync(filepath)) {
        res.json({
          success: true,
          filename,
          downloadUrl: `/api/file/${filename}`
        });
      } else {
        res.status(500).json({ error: 'Download failed' });
      }
    }
  } catch (error) {
    console.error('Download error:', error);
    res.status(500).json({ error: 'Download failed' });
  }
});

// Serve downloaded file
app.get('/api/file/:filename', (req, res) => {
  const filepath = path.join(downloadsDir, req.params.filename);
  
  if (fs.existsSync(filepath)) {
    res.download(filepath, 'video.mp4', (err) => {
      if (err) {
        console.error('Error serving file:', err);
      }
      // Delete file after download
      setTimeout(() => {
        if (fs.existsSync(filepath)) {
          fs.unlinkSync(filepath);
        }
      }, 5000);
    });
  } else {
    res.status(404).json({ error: 'File not found' });
  }
});

app.listen(PORT, () => {
  console.log(`Server running on http://localhost:${PORT}`);
});