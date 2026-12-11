'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { House, LibraryBig, Search } from 'lucide-react';
import { useIsTV } from '@/lib/contexts/TVContext';

interface MobileNavigationProps {
  onHome?: () => void;
  onSearch?: () => void;
  searching?: boolean;
}

export function MobileNavigation({ onHome, onSearch, searching }: MobileNavigationProps) {
  const pathname = usePathname();
  const isTV = useIsTV();
  const onHomePage = pathname === '/';

  // The ordinary home owns its reset/search actions. Secondary pages use real links.
  if (isTV || (onHomePage ? !onSearch : !['/favorites', '/settings'].includes(pathname))) return null;
  const item = 'kv-mobile-nav-item';

  return (
    <nav className="kv-mobile-nav" aria-label="手机导航">
      {onHome ? (
        <button type="button" className={item} aria-current={!searching ? 'page' : undefined} onClick={onHome}>
          <House aria-hidden="true" size={21} /><span>首页</span>
        </button>
      ) : (
        <Link href="/" className={item}><House aria-hidden="true" size={21} /><span>首页</span></Link>
      )}
      {onSearch ? (
        <button type="button" className={item} aria-current={searching ? 'page' : undefined} onClick={onSearch}>
          <Search aria-hidden="true" size={21} /><span>搜索</span>
        </button>
      ) : (
        <Link href="/#kvideo-search" className={item}><Search aria-hidden="true" size={21} /><span>搜索</span></Link>
      )}
      <Link href="/favorites" className={item} aria-current={pathname === '/favorites' ? 'page' : undefined} aria-label="片库（收藏）">
        <LibraryBig aria-hidden="true" size={21} /><span>片库</span>
      </Link>
    </nav>
  );
}
