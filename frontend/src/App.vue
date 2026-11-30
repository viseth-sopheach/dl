<template>
  <div class="min-h-screen bg-linaer-to-br from-purple-600 via-pink-500 to-red-500 py-12 px-4">
    <div class="max-w-3xl mx-auto">
      <!-- Header -->
      <div class="text-center mb-8">
        <h1 class="text-5xl font-bold text-white mb-4">Video Downloader</h1>
        <p class="text-white text-lg opacity-90">
          Download videos from YouTube, Facebook, and TikTok
        </p>
      </div>

      <!-- Main Card -->
      <div class="bg-white rounded-2xl shadow-2xl p-8">
        <!-- Platform Indicators -->
        <div class="flex justify-center gap-4 mb-8">
          <div class="flex items-center gap-2 px-4 py-2 bg-red-100 rounded-full">
            <svg class="w-6 h-6 text-red-600" fill="currentColor" viewBox="0 0 24 24">
              <path d="M23.498 6.186a3.016 3.016 0 0 0-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 0 0 .502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 0 0 2.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 0 0 2.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814zM9.545 15.568V8.432L15.818 12l-6.273 3.568z"/>
            </svg>
            <span class="text-sm font-semibold text-red-600">YouTube</span>
          </div>
          <div class="flex items-center gap-2 px-4 py-2 bg-blue-100 rounded-full">
            <svg class="w-6 h-6 text-blue-600" fill="currentColor" viewBox="0 0 24 24">
              <path d="M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z"/>
            </svg>
            <span class="text-sm font-semibold text-blue-600">Facebook</span>
          </div>
          <div class="flex items-center gap-2 px-4 py-2 bg-gray-900 rounded-full">
            <svg class="w-6 h-6 text-white" fill="currentColor" viewBox="0 0 24 24">
              <path d="M12.525.02c1.31-.02 2.61-.01 3.91-.02.08 1.53.63 3.09 1.75 4.17 1.12 1.11 2.7 1.62 4.24 1.79v4.03c-1.44-.05-2.89-.35-4.2-.97-.57-.26-1.1-.59-1.62-.93-.01 2.92.01 5.84-.02 8.75-.08 1.4-.54 2.79-1.35 3.94-1.31 1.92-3.58 3.17-5.91 3.21-1.43.08-2.86-.31-4.08-1.03-2.02-1.19-3.44-3.37-3.65-5.71-.02-.5-.03-1-.01-1.49.18-1.9 1.12-3.72 2.58-4.96 1.66-1.44 3.98-2.13 6.15-1.72.02 1.48-.04 2.96-.04 4.44-.99-.32-2.15-.23-3.02.37-.63.41-1.11 1.04-1.36 1.75-.21.51-.15 1.07-.14 1.61.24 1.64 1.82 3.02 3.5 2.87 1.12-.01 2.19-.66 2.77-1.61.19-.33.4-.67.41-1.06.1-1.79.06-3.57.07-5.36.01-4.03-.01-8.05.02-12.07z"/>
            </svg>
            <span class="text-sm font-semibold text-white">TikTok</span>
          </div>
        </div>

        <!-- URL Input -->
        <div class="mb-6">
          <label class="block text-gray-700 font-semibold mb-2">Video URL</label>
          <div class="flex gap-2">
            <input
              v-model="videoUrl"
              type="text"
              placeholder="Paste video URL here..."
              class="flex-1 px-4 py-3 border-2 border-gray-300 rounded-lg focus:border-purple-500 focus:outline-none transition"
              @keyup.enter="getVideoInfo"
            />
            <button
              @click="getVideoInfo"
              :disabled="loading || !videoUrl"
              class="px-6 py-3 bg-purple-600 text-white font-semibold rounded-lg hover:bg-purple-700 disabled:bg-gray-400 disabled:cursor-not-allowed transition"
            >
              {{ loading ? 'Loading...' : 'Get Info' }}
            </button>
          </div>
        </div>

        <!-- Error Message -->
        <div v-if="error" class="mb-6 p-4 bg-red-100 border-l-4 border-red-500 text-red-700 rounded">
          <p class="font-semibold">Error</p>
          <p>{{ error }}</p>
        </div>

        <!-- Video Info -->
        <div v-if="videoInfo" class="mb-6 p-6 bg-linear-to-r from-purple-50 to-pink-50 rounded-xl">
          <div class="flex gap-4">
            <img
              v-if="videoInfo.thumbnail"
              :src="videoInfo.thumbnail"
              alt="Video thumbnail"
              class="w-32 h-32 object-cover rounded-lg shadow-md"
            />
            <div class="flex-1">
              <h3 class="text-xl font-bold text-gray-800 mb-2">{{ videoInfo.title }}</h3>
              <div class="flex items-center gap-4 text-sm text-gray-600">
                <span class="flex items-center gap-1">
                  <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z"/>
                  </svg>
                  {{ formatDuration(videoInfo.duration) }}
                </span>
                <span class="px-3 py-1 bg-white rounded-full font-semibold capitalize">
                  {{ videoInfo.platform }}
                </span>
              </div>
            </div>
          </div>
        </div>

        <!-- Download Button -->
        <div v-if="videoInfo" class="text-center">
          <button
            @click="downloadVideo"
            :disabled="downloading"
            class="px-8 py-4 bg-linear-to-r from-green-500 to-emerald-600 text-white font-bold text-lg rounded-xl hover:from-green-600 hover:to-emerald-700 disabled:from-gray-400 disabled:to-gray-500 disabled:cursor-not-allowed transition transform hover:scale-105 shadow-lg"
          >
            <span v-if="downloading" class="flex items-center gap-2">
              <svg class="animate-spin h-5 w-5" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"/>
              </svg>
              Downloading...
            </span>
            <span v-else class="flex items-center gap-2 justify-center">
              <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4"/>
              </svg>
              Download Video
            </span>
          </button>
        </div>

        <!-- Success Message -->
        <div v-if="downloadSuccess" class="mt-6 p-4 bg-green-100 border-l-4 border-green-500 text-green-700 rounded">
          <p class="font-semibold">Success!</p>
          <p>Your video download has started.</p>
        </div>
      </div>

      <!-- Footer -->
      <div class="text-center mt-8 text-white">
        <p class="opacity-75">
          Paste a video URL from YouTube, Facebook, or TikTok and click download
        </p>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue';

const API_URL = 'http://localhost:3000';

const videoUrl = ref('');
const videoInfo = ref(null);
const loading = ref(false);
const downloading = ref(false);
const error = ref('');
const downloadSuccess = ref(false);

const getVideoInfo = async () => {
  if (!videoUrl.value) return;
  
  loading.value = true;
  error.value = '';
  videoInfo.value = null;
  downloadSuccess.value = false;
  
  try {
    const response = await fetch(`${API_URL}/api/info`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ url: videoUrl.value }),
    });
    
    const data = await response.json();
    
    if (response.ok) {
      videoInfo.value = data;
    } else {
      error.value = data.error || 'Failed to get video information';
    }
  } catch (err) {
    error.value = 'Network error. Make sure the backend server is running.';
  } finally {
    loading.value = false;
  }
};

const downloadVideo = async () => {
  downloading.value = true;
  error.value = '';
  downloadSuccess.value = false;
  
  try {
    const response = await fetch(`${API_URL}/api/download`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ url: videoUrl.value }),
    });
    
    const data = await response.json();
    
    if (response.ok) {
      downloadSuccess.value = true;
      // Trigger file download
      window.open(`${API_URL}${data.downloadUrl}`, '_blank');
      
      // Reset after 3 seconds
      setTimeout(() => {
        downloadSuccess.value = false;
        videoInfo.value = null;
        videoUrl.value = '';
      }, 3000);
    } else {
      error.value = data.error || 'Download failed';
    }
  } catch (err) {
    error.value = 'Download failed. Please try again.';
  } finally {
    downloading.value = false;
  }
};

const formatDuration = (seconds) => {
  const hrs = Math.floor(seconds / 3600);
  const mins = Math.floor((seconds % 3600) / 60);
  const secs = seconds % 60;
  
  if (hrs > 0) {
    return `${hrs}:${mins.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}`;
  }
  return `${mins}:${secs.toString().padStart(2, '0')}`;
};
</script>