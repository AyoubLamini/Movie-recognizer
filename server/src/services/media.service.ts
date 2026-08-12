import sharp from 'sharp';
import ffmpeg from 'fluent-ffmpeg';
import ffmpegInstaller from '@ffmpeg-installer/ffmpeg';
import fs from 'fs/promises';
import path from 'path';
import os from 'os';
import crypto from 'crypto';

// Set ffmpeg binary path from installer
if (ffmpegInstaller.path) {
  ffmpeg.setFfmpegPath(ffmpegInstaller.path);
}

export class MediaService {
  private static tempBaseDir = path.join(os.tmpdir(), 'movie_recognition_temp');

  /**
   * Ensure temporary directory exists
   */
  private static async ensureTempDir(): Promise<string> {
    const dir = path.join(this.tempBaseDir, crypto.randomBytes(8).toString('hex'));
    await fs.mkdir(dir, { recursive: true });
    return dir;
  }

  /**
   * Resize and compress an image according to best practices
   * - Longest side max 1600px
   * - JPEG compression with quality 80-85%
   */
  static async processImage(imageBuffer: Buffer): Promise<Buffer> {
    const image = sharp(imageBuffer);
    const metadata = await image.metadata();

    if (!metadata.width || !metadata.height) {
      throw new Error('Invalid or unreadable image file');
    }

    const maxDimension = 1600;
    const isLarger = metadata.width > maxDimension || metadata.height > maxDimension;

    let pipeline = image.rotate(); // Auto-rotate based on EXIF

    if (isLarger) {
      pipeline = pipeline.resize({
        width: metadata.width >= metadata.height ? maxDimension : undefined,
        height: metadata.height > metadata.width ? maxDimension : undefined,
        fit: 'inside',
        withoutEnlargement: true,
      });
    }

    return await pipeline
      .jpeg({
        quality: 82,
        mozjpeg: true,
      })
      .toBuffer();
  }

  /**
   * Save uploaded video to temp file, probe duration, and extract 6-8 representative frames
   */
  static async extractVideoFrames(
    videoBuffer: Buffer,
    originalFilename: string,
    targetFrameCount: number = 7
  ): Promise<Buffer[]> {
    const tempDir = await this.ensureTempDir();
    const videoExt = path.extname(originalFilename) || '.mp4';
    const tempVideoPath = path.join(tempDir, `input_${Date.now()}${videoExt}`);

    try {
      await fs.writeFile(tempVideoPath, videoBuffer);

      // Probe video duration
      const durationSeconds = await this.getVideoDuration(tempVideoPath);
      const safeDuration = Math.max(durationSeconds, 1);

      // Calculate timestamps across the video (skip first 5% and last 5% to avoid black intro/outro)
      const count = Math.max(3, Math.min(targetFrameCount, 10));
      const startSec = safeDuration * 0.05;
      const endSec = safeDuration * 0.95;
      const interval = (endSec - startSec) / (count - 1 || 1);

      const timestamps: string[] = [];
      for (let i = 0; i < count; i++) {
        const timeSec = startSec + i * interval;
        timestamps.push(timeSec.toFixed(2));
      }

      // Extract frames
      const frameFiles: string[] = [];
      await new Promise<void>((resolve, reject) => {
        ffmpeg(tempVideoPath)
          .screenshots({
            timestamps,
            filename: 'frame-%i.jpg',
            folder: tempDir,
            size: '1280x?', // Scale to max 1280 width maintaining aspect ratio
          })
          .on('end', () => resolve())
          .on('error', (err) => reject(err));
      });

      // Read extracted frame files and optimize them with Sharp
      const dirContents = await fs.readdir(tempDir);
      const frameFileNames = dirContents
        .filter((file) => file.startsWith('frame-') && file.endsWith('.jpg'))
        .sort();

      if (frameFileNames.length === 0) {
        throw new Error('Failed to extract any frames from video');
      }

      const frameBuffers: Buffer[] = [];
      for (const fileName of frameFileNames) {
        const filePath = path.join(tempDir, fileName);
        const rawBuf = await fs.readFile(filePath);
        const optimizedBuf = await this.processImage(rawBuf);
        frameBuffers.push(optimizedBuf);
      }

      return frameBuffers;
    } finally {
      // Clean up entire temp directory
      try {
        await fs.rm(tempDir, { recursive: true, force: true });
      } catch (err) {
        console.warn(`Warning: failed to clean up temp dir ${tempDir}:`, err);
      }
    }
  }

  /**
   * Probe video duration using ffmpeg ffprobe
   */
  private static getVideoDuration(videoPath: string): Promise<number> {
    return new Promise((resolve) => {
      ffmpeg.ffprobe(videoPath, (err, metadata) => {
        if (err || !metadata || !metadata.format || !metadata.format.duration) {
          // Default fallback duration of 10s if probe fails
          resolve(10);
        } else {
          resolve(metadata.format.duration);
        }
      });
    });
  }
}
