'use client';

import { useEffect, useCallback } from 'react';
import { usePathname, useSearchParams } from 'next/navigation';
import { settingsStore } from '@/lib/store/settings-store';

/**
 * ScrollPositionManager - Maintains scroll position across navigation and refreshes
 * Uses sessionStorage to persist scroll state per URL
 */
export function ScrollPositionManager() {
    const pathname = usePathname();
    const searchParams = useSearchParams();

    // Create a unique key for the current page including search params
    const getPageKey = useCallback(() => {
        const params = searchParams.toString();
        return `scroll-pos:${pathname}${params ? '?' + params : ''}`;
    }, [pathname, searchParams]);

    useEffect(() => {
        if (!settingsStore.getSettings().rememberScrollPosition) return;
        let position: number;
        try { position = Number(sessionStorage.getItem(getPageKey())); }
        catch { return; }
        if (!Number.isFinite(position) || position <= 0) return;

        let attempts = 0;
        let timer: ReturnType<typeof setTimeout>;
        const restore = () => {
            window.scrollTo({ top: position, behavior: 'instant' });
            if (Math.abs(window.scrollY - position) >= 10 && ++attempts < 10) {
                timer = setTimeout(restore, 200);
            }
        };
        const cancel = () => clearTimeout(timer);
        timer = setTimeout(restore, 100);
        window.addEventListener('touchstart', cancel, { passive: true });
        window.addEventListener('wheel', cancel, { passive: true });
        return () => {
            cancel();
            window.removeEventListener('touchstart', cancel);
            window.removeEventListener('wheel', cancel);
        };
    }, [getPageKey]);

    useEffect(() => {
        const key = getPageKey();
        let latestPosition: number | undefined;
        let timer: ReturnType<typeof setTimeout>;

        const flush = () => {
            if (latestPosition === undefined || !settingsStore.getSettings().rememberScrollPosition) return;
            try {
                if (latestPosition > 0) sessionStorage.setItem(key, String(latestPosition));
                else sessionStorage.removeItem(key);
            } catch { /* storage may be unavailable */ }
            latestPosition = undefined;
        };
        const handleScroll = () => {
            latestPosition = window.scrollY;
            clearTimeout(timer);
            timer = setTimeout(flush, 150);
        };

        window.addEventListener('scroll', handleScroll, { passive: true });
        window.addEventListener('pagehide', flush);
        return () => {
            window.removeEventListener('scroll', handleScroll);
            window.removeEventListener('pagehide', flush);
            clearTimeout(timer);
            flush();
        };
    }, [getPageKey]);

    return null;
}
