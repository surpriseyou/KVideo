'use client';

import { createContext, useContext, useEffect, useState, useSyncExternalStore, type ReactNode } from 'react';
import { Download, WifiOff } from 'lucide-react';
import { useIsTV } from '@/lib/contexts/TVContext';

type InstallPromptEvent = Event & {
  prompt(): Promise<unknown>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
};

const standaloneQuery = '(display-mode: standalone)';
const no = () => false;
const yes = () => true;

function subscribeOnline(callback: () => void) {
  window.addEventListener('online', callback);
  window.addEventListener('offline', callback);
  return () => {
    window.removeEventListener('online', callback);
    window.removeEventListener('offline', callback);
  };
}
const isOnline = () => navigator.onLine;

function subscribeDisplayMode(callback: () => void) {
  const media = window.matchMedia(standaloneQuery);
  media.addEventListener('change', callback);
  return () => media.removeEventListener('change', callback);
}
const isStandalone = () => window.matchMedia(standaloneQuery).matches ||
  (navigator as Navigator & { standalone?: boolean }).standalone === true ||
  navigator.userAgent.includes(' KVideoAndroid/');

const PwaContext = createContext<{
  promptEvent: InstallPromptEvent | null;
  clearPrompt: () => void;
  installed: boolean;
  online: boolean;
} | null>(null);

export function MobilePwaProvider({ children }: { children: ReactNode }) {
  const [promptEvent, setPromptEvent] = useState<InstallPromptEvent | null>(null);
  const [installed, setInstalled] = useState(false);
  const standalone = useSyncExternalStore(subscribeDisplayMode, isStandalone, no);
  const online = useSyncExternalStore(subscribeOnline, isOnline, yes);
  const isTV = useIsTV();

  useEffect(() => {
    if (isTV || standalone) return;
    const capture = (event: Event) => {
      // Keep the browser's default behavior on devices where the install card is hidden.
      if (!window.matchMedia('(max-width: 47.999rem)').matches) return;
      event.preventDefault();
      setPromptEvent(event as InstallPromptEvent);
    };
    const finish = () => {
      setInstalled(true);
      setPromptEvent(null);
    };
    window.addEventListener('beforeinstallprompt', capture);
    window.addEventListener('appinstalled', finish);
    return () => {
      window.removeEventListener('beforeinstallprompt', capture);
      window.removeEventListener('appinstalled', finish);
    };
  }, [isTV, standalone]);

  return (
    <PwaContext.Provider value={{ promptEvent, clearPrompt: () => setPromptEvent(null), online, installed: installed || standalone }}>
      {!isTV && !online && (
        <div className="kv-offline-notice" role="status">
          <WifiOff size={18} aria-hidden="true" />
          <span>网络已断开。搜索和在线播放需要联网，恢复连接后可重试。</span>
        </div>
      )}
      {children}
    </PwaContext.Provider>
  );
}

export function MobilePwaInstallCard() {
  const pwa = useContext(PwaContext);
  const isTV = useIsTV();
  const [promptPending, setPromptPending] = useState(false);
  const [tip, setTip] = useState('');

  if (!pwa || isTV || pwa.installed) return null;

  const install = async () => {
    if (!pwa.promptEvent || promptPending) return;
    const event = pwa.promptEvent;
    setPromptPending(true);
    setTip('');
    pwa.clearPrompt(); // Each event can open the browser prompt only once.
    try {
      await event.prompt();
      const choice = await event.userChoice;
      if (choice.outcome === 'dismissed') setTip('已取消。也可以稍后从浏览器菜单安装。');
    } catch {
      setTip('浏览器未打开安装窗口，请使用菜单中的安装选项。');
    } finally {
      setPromptPending(false);
    }
  };

  return (
    <section className="kv-pwa-card" aria-labelledby="kv-pwa-heading">
      <h2 id="kv-pwa-heading">添加到主屏幕</h2>
      <p>从手机桌面直接打开 KVideo。搜索和播放仍需联网。</p>
      {pwa.promptEvent && (
        <button type="button" onClick={install} disabled={!pwa.online || promptPending}>
          <Download size={18} aria-hidden="true" /> 安装 KVideo
        </button>
      )}
      <details open={pwa.promptEvent ? undefined : true}>
        <summary>浏览器安装方法</summary>
        <ul>
          <li>iPhone：用 Safari 打开，选「分享」→「添加到主屏幕」；如果有「作为网页 App 打开」，请开启。</li>
          <li>Android：打开 Chrome 菜单，选「安装应用」或「添加到主屏幕」。</li>
        </ul>
      </details>
      {tip && <p role="status">{tip}</p>}
    </section>
  );
}
