import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { EdgeTTS } from 'edge-tts-universal';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(__dirname, '..');
const textsPath = path.join(__dirname, 'audio_texts.json');
const audioDir = path.join(projectRoot, 'assets', 'audio');
const manifestPath = path.join(audioDir, 'manifest.json');

const VOICE = 'en-GB-SoniaNeural';
const CONCURRENCY = 5;
const MAX_RETRIES = 3;

async function fileHasContent(filePath) {
  try {
    const stat = await fs.stat(filePath);
    return stat.size > 0;
  } catch {
    return false;
  }
}

async function synthesizeWithRetry(text, outFile) {
  let lastError;
  for (let attempt = 1; attempt <= MAX_RETRIES; attempt++) {
    try {
      const tts = new EdgeTTS(text, VOICE);
      const result = await tts.synthesize();
      const buffer = Buffer.from(await result.audio.arrayBuffer());
      if (buffer.length === 0) {
        throw new Error('Received empty audio buffer');
      }
      await fs.writeFile(outFile, buffer);
      return;
    } catch (error) {
      lastError = error;
      if (attempt < MAX_RETRIES) {
        await new Promise((resolve) => setTimeout(resolve, attempt * 800));
      }
    }
  }
  throw lastError;
}

async function main() {
  const rawTexts = await fs.readFile(textsPath, 'utf8');
  const texts = JSON.parse(rawTexts);
  await fs.mkdir(audioDir, { recursive: true });

  const manifest = {};
  let completed = 0;
  let skipped = 0;
  let nextIndex = 0;

  async function worker() {
    while (true) {
      const index = nextIndex++;
      if (index >= texts.length) return;

      const text = texts[index];
      const fileName = `clip_${String(index + 1).padStart(4, '0')}.mp3`;
      const fullPath = path.join(audioDir, fileName);

      if (await fileHasContent(fullPath)) {
        skipped++;
        manifest[text] = `audio/${fileName}`;
      } else {
        await synthesizeWithRetry(text, fullPath);
        manifest[text] = `audio/${fileName}`;
      }

      completed++;
      if (completed % 50 === 0 || completed === texts.length) {
        console.log(
          `Progress: ${completed}/${texts.length} (${skipped} cached)`
        );
      }
    }
  }

  const workers = Array.from(
    { length: Math.min(CONCURRENCY, texts.length) },
    () => worker()
  );
  try {
    await Promise.all(workers);
  } finally {
    const orderedManifest = {};
    for (const text of texts) {
      if (manifest[text]) {
        orderedManifest[text] = manifest[text];
      }
    }
    await fs.writeFile(
      manifestPath,
      JSON.stringify(orderedManifest, null, 2),
      'utf8'
    );
  }
  console.log(
    `Done! Generated/verified ${texts.length} ${VOICE} clips in ${audioDir}`
  );
}

main().catch((error) => {
  console.error('Audio generation failed:', error);
  process.exit(1);
});
