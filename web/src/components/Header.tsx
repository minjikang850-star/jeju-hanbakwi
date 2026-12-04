"use client";

// 넓은 화면: 위쪽 메뉴 / 768px 미만: 아래쪽 탭 4개
import Link from "next/link";
import { usePathname } from "next/navigation";
import { Footprints, MapPinPlusInside, MessageCircle, Route, Waves, type LucideIcon } from "lucide-react";
import { BRAND, NAV_ITEMS } from "@/lib/brand";

const ICONS: Record<(typeof NAV_ITEMS)[number]["icon"], LucideIcon> = {
  waves: Waves,
  route: Route,
  pin: MapPinPlusInside,
  chat: MessageCircle,
};

// 지금 주소가 메뉴의 href 에 해당하는지("/" 는 정확히 같을 때만)
function matches(pathname: string, href: string) {
  return href === "/" ? pathname === "/" : pathname === href || pathname.startsWith(href + "/");
}

// 맞는 메뉴가 여럿이면 가장 긴 주소 하나만 켭니다. (메뉴가 늘어도 두 개가 함께 켜지지 않게)
function activeHref(pathname: string) {
  return NAV_ITEMS.map((i) => i.href as string)
    .filter((href) => matches(pathname, href))
    .sort((a, b) => b.length - a.length)[0];
}

export function Header() {
  const pathname = usePathname();
  const current = activeHref(pathname);

  return (
    <>
      <header className="sticky top-0 z-40 border-b border-line bg-surface/95 backdrop-blur">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-4">
          <Link href="/" className="flex items-center gap-2 text-xl font-extrabold text-ink">
            {/* 로고: 바당길(올레)을 걷는 발자국. (물결 아이콘은 "해안·포구" 메뉴에서 씀) */}
            <span className="flex size-8 items-center justify-center rounded-full bg-primary text-white">
              <Footprints size={18} aria-hidden="true" />
            </span>
            {BRAND.name}
          </Link>
          {/* 넓은 화면에서만 보이는 상단 메뉴 */}
          <nav aria-label="주요 메뉴" className="hidden gap-1 md:flex">
            {NAV_ITEMS.map((item) => {
              const active = item.href === current;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  aria-current={active ? "page" : undefined}
                  className={`rounded-pill px-4 py-2 text-sm font-semibold transition-colors ${
                    active ? "bg-ink text-white" : "text-ink hover:bg-sand"
                  }`}
                >
                  {item.label}
                </Link>
              );
            })}
          </nav>
        </div>
      </header>

      {/* 좁은 화면에서만 보이는 하단 탭 */}
      <nav
        aria-label="하단 메뉴"
        className="fixed inset-x-0 bottom-0 z-40 grid grid-cols-4 border-t border-line bg-surface md:hidden"
      >
        {NAV_ITEMS.map((item) => {
          const Icon = ICONS[item.icon];
          const active = item.href === current;
          return (
            <Link
              key={item.href}
              href={item.href}
              aria-current={active ? "page" : undefined}
              aria-label={item.label}
              className={`flex flex-col items-center gap-0.5 py-2 text-xs font-semibold ${
                active ? "text-primary" : "text-muted"
              }`}
            >
              <Icon size={22} aria-hidden="true" />
              {item.short}
            </Link>
          );
        })}
      </nav>
    </>
  );
}
