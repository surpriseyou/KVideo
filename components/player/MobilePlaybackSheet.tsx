'use client';

import { useEffect, useRef, useSyncExternalStore, type ReactNode } from 'react';
import { ListVideo, X } from 'lucide-react';
import { useIsTV } from '@/lib/contexts/TVContext';

const PHONE = '(max-width: 47.999rem)';
function subscribe(callback: () => void) {
  const media = window.matchMedia(PHONE);
  media.addEventListener('change', callback);
  return () => media.removeEventListener('change', callback);
}
const getSnapshot = () => window.matchMedia(PHONE).matches;
const getServerSnapshot = () => false;

export function usePhonePlaybackLayout() {
  const isTV = useIsTV();
  const phone = useSyncExternalStore(subscribe, getSnapshot, getServerSnapshot);
  return phone && !isTV;
}

export function MobilePlaybackSheet({ children }: { children: (close: () => void) => ReactNode }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const trigger = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    const element = dialog.current;
    return () => {
      if (element?.open) element.close();
    };
  }, []);

  return (
    <>
      <button ref={trigger} type="button" aria-haspopup="dialog" className="kv-mobile-sheet-trigger"
        onClick={() => dialog.current?.showModal()}>
        <ListVideo size={20} aria-hidden="true" />选集与换源
      </button>
      <dialog ref={dialog} className="kv-mobile-sheet" aria-labelledby="kv-playback-sheet-title"
        onClose={() => trigger.current?.focus({ preventScroll: true })}
        onClick={(event) => {
          if (event.target === event.currentTarget) {
            const bounds = event.currentTarget.getBoundingClientRect();
            if (event.clientY < bounds.top) event.currentTarget.close();
          }
        }}>
        <header className="kv-mobile-sheet-header">
          <h2 id="kv-playback-sheet-title">选集与换源</h2>
          <button type="button" aria-label="关闭选集与换源" onClick={() => dialog.current?.close()}>
            <X size={22} aria-hidden="true" />
          </button>
        </header>
        <div className="kv-mobile-sheet-content">{children(() => dialog.current?.close())}</div>
      </dialog>
    </>
  );
}
