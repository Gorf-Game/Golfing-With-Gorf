const {app, BrowserWindow, Menu, ipcMain, session, net, dialog} = require('electron');
const path = require('path');
const {newest} = require('./update');
const config = require('./config.json');

app.commandLine.appendSwitch('force_high_performance_gpu');
app.commandLine.appendSwitch('autoplay-policy', 'no-user-gesture-required');
/* players on the same home network find each other directly */
app.commandLine.appendSwitch('disable-features', 'WebRtcHideLocalIpsWithMdns');
Menu.setApplicationMenu(null);

function open() {
  const win = new BrowserWindow({
    width: 1280, height: 800, minWidth: 720, minHeight: 480, show: false,
    backgroundColor: '#dcd8cc', title: 'Golfing With Gorf',
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true, nodeIntegration: false, sandbox: true,
      backgroundThrottling: false /* stay in the game while minimised */
    }
  });
  win.once('ready-to-show', () => { win.maximize(); win.show(); });
  const toggle = () => win.setFullScreen(!win.isFullScreen());
  win.webContents.on('before-input-event', (e, k) => {
    if (k.type === 'keyDown' && k.key === 'F11' && !k.isAutoRepeat) { toggle(); e.preventDefault(); }
  });
  win.webContents.setWindowOpenHandler(() => ({action: 'deny'}));
  win.webContents.on('will-navigate', e => e.preventDefault());
  ipcMain.on('fullscreen', toggle);
  ipcMain.on('quit', () => win.close());
  /* GOLF_SERVER=host:port uses your own PeerServer instead of the public one */
  win.loadFile(path.join(__dirname, 'wait.html'));
  const base = (process.env.GOLF_UPDATES || config.updates || '').replace(/\/$/, '');
  newest({fetch: (u, o) => net.fetch(u, o), base, bundled: path.join(__dirname, 'game'), store: path.join(app.getPath('userData'), 'game')}).then(g => {
    if (win.isDestroyed()) return;
    console.log(`game build ${g.build}: ${g.how}`);
    if (g.needShell) dialog.showMessageBox(win, {type: 'info', title: 'Golfing With Gorf', message: 'There is a new version of the game to download.', detail: 'Ask the person who sent you this game for the new file' + (config.download ? ', or get it from ' + config.download : '') + '. Until then you can only play with people who have this version.'});
    win.loadFile(path.join(g.dir, 'index.html'), process.env.GOLF_SERVER ? {query: {server: process.env.GOLF_SERVER}} : {});
  });
}
app.whenReady().then(() => {
  session.defaultSession.setPermissionRequestHandler((_w, what, ok) => ok(what === 'pointerLock' || what === 'fullscreen'));
  open();
});
app.on('window-all-closed', () => app.quit());
