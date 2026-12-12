// The small, safe bridge between the windows and the app.
"use strict";
const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("pomo", {
  state: () => ipcRenderer.invoke("state"),
  week: (offset) => ipcRenderer.invoke("week", offset),
  month: (offset) => ipcRenderer.invoke("month", offset),
  info: () => ipcRenderer.invoke("info"),
  action: (name, ...args) => ipcRenderer.send("action", name, ...args),
  previewMood: (mood) => ipcRenderer.send("preview-mood", mood),
  seenPals: () => ipcRenderer.send("seen-pals"),
  onboarded: () => ipcRenderer.send("onboarded"),
  resize: (height) => ipcRenderer.send("resize", height),
  hide: () => ipcRenderer.send("hide"),
  open: (which) => ipcRenderer.send("open", which),
  share: (text) => ipcRenderer.invoke("share", text),
  loginItem: () => ipcRenderer.invoke("login-item"),
  setLoginItem: (on) => ipcRenderer.invoke("set-login-item", on),
  quit: () => ipcRenderer.send("quit"),
  onState: (fn) => ipcRenderer.on("state", (_e, s) => fn(s)),
  onPlay: (fn) => ipcRenderer.on("play", (_e, sfx, loud) => fn(sfx, loud)),
  onShown: (fn) => ipcRenderer.on("shown", () => fn()),
});
