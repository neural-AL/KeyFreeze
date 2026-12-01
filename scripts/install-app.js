const {
  accessSync,
  constants,
  createWriteStream,
  lstatSync,
  mkdtempSync,
  mkdirSync,
  readdirSync,
  renameSync,
  rmSync,
} = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const { Readable } = require('node:stream');
const { pipeline } = require('node:stream/promises');

const RELEASE_URL = 'https://github.com/neural-AL/KeyFreeze/releases/latest/download/KeyFreeze.zip';
const APPLICATIONS_PATH = '/Applications';
const APP_NAME = 'KeyFreeze.app';

function pathExists(targetPath) {
  try {
    lstatSync(targetPath);
    return true;
  } catch (error) {
    if (error.code === 'ENOENT') return false;
    throw error;
  }
}

function findAppBundles(directory) {
  const bundles = [];
  for (const entry of readdirSync(directory, { withFileTypes: true })) {
    if (!entry.isDirectory()) continue;

    const entryPath = path.join(directory, entry.name);
    if (entry.name === APP_NAME) {
      bundles.push(entryPath);
    } else {
      bundles.push(...findAppBundles(entryPath));
    }
  }
  return bundles;
}

function permissionError(cause) {
  return new Error(
    `Cannot install KeyFreeze.app to ${APPLICATIONS_PATH}. Ensure your account can write there, then retry npm install -g @com_44/keyfreeze.`,
    { cause },
  );
}

async function installApp() {
  if (process.env.npm_config_global !== 'true') {
    console.log('Skipping app installation: install KeyFreeze globally with `npm install -g @com_44/keyfreeze`.');
    return;
  }

  if (process.platform !== 'darwin') {
    throw new Error('KeyFreeze can only be installed on macOS.');
  }

  const targetPath = path.join(APPLICATIONS_PATH, APP_NAME);
  if (pathExists(targetPath)) {
    throw new Error(`${targetPath} already exists. It was left untouched; move it before reinstalling KeyFreeze.`);
  }

  try {
    accessSync(APPLICATIONS_PATH, constants.W_OK);
  } catch (error) {
    throw permissionError(error);
  }

  const downloadDirectory = mkdtempSync(path.join(os.tmpdir(), 'keyfreeze-install-'));
  const archivePath = path.join(downloadDirectory, 'KeyFreeze.zip');
  const extractionPath = path.join(downloadDirectory, 'extracted');

  let stagingDirectory;
  try {
    mkdirSync(extractionPath);
    const response = await fetch(RELEASE_URL);
    if (!response.ok) {
      throw new Error(`GitHub release download failed with HTTP ${response.status}.`);
    }
    if (!response.body) {
      throw new Error('GitHub release download returned an empty response.');
    }

    await pipeline(Readable.fromWeb(response.body), createWriteStream(archivePath));
    execFileSync('/usr/bin/ditto', ['-x', '-k', archivePath, extractionPath], { stdio: 'inherit' });

    const appBundles = findAppBundles(extractionPath);
    if (appBundles.length !== 1) {
      throw new Error(`Expected one ${APP_NAME} in the GitHub release archive, found ${appBundles.length}.`);
    }

    if (pathExists(targetPath)) {
      throw new Error(`${targetPath} already exists. It was left untouched; move it before reinstalling KeyFreeze.`);
    }

    try {
      stagingDirectory = mkdtempSync(path.join(APPLICATIONS_PATH, '.KeyFreeze-install-'));
    } catch (error) {
      throw permissionError(error);
    }

    const stagedAppPath = path.join(stagingDirectory, APP_NAME);
    execFileSync('/usr/bin/ditto', [appBundles[0], stagedAppPath], { stdio: 'inherit' });
    try {
      renameSync(stagedAppPath, targetPath);
    } catch (error) {
      if (error.code === 'EEXIST' || error.code === 'ENOTEMPTY') {
        throw new Error(`${targetPath} already exists. It was left untouched; move it before reinstalling KeyFreeze.`);
      }
      throw error;
    }

    console.log(`Installed ${APP_NAME} to ${targetPath}.`);
    try {
      execFileSync('/usr/bin/open', [targetPath], { stdio: 'inherit' });
    } catch (error) {
      throw new Error(
        `Installed ${APP_NAME}, but could not open it automatically. Open it manually at ${targetPath}.`,
        { cause: error },
      );
    }
    console.log(`Opened ${APP_NAME}.`);
  } finally {
    rmSync(downloadDirectory, { recursive: true, force: true });
    if (stagingDirectory) {
      rmSync(stagingDirectory, { recursive: true, force: true });
    }
  }
}

installApp().catch((error) => {
  console.error(`KeyFreeze installation failed: ${error.message}`);
  process.exitCode = 1;
});
