const {contextBridge, ipcRenderer} = require('electron');
contextBridge.exposeInMainWorld('desktop', {fullscreen: () => ipcRenderer.send('fullscreen'), quit: () => ipcRenderer.send('quit')});
