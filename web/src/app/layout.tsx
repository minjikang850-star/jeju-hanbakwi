import type { Metadata, Viewport } from "next";
import "./globals.css";
import { AuthProvider } from "@/components/AuthProvider";
import { Header } from "@/components/Header";
import Link from "next/link";
import { ACCOUNT_TEXT, BRAND, OFFICIAL_LINKS, PRIVACY_TEXT } from "@/lib/brand";

export const metadata: Metadata = {
  title: { default: `${BRAND.name} - ${BRAND.tagline}`, template: `%s | ${BRAND.name}` },
  description: BRAND.description,
};

export const viewport: Viewport = { themeColor: "#164B55" }; // deep ocean (globals.css 의 primary 와 같게)

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko">
      <head>
        {/* Pretendard 글꼴. 불러오지 못하면 globals.css 의 시스템 글꼴로 대체됩니다. */}
        <link
          rel="stylesheet"
          href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css"
        />
      </head>
      <body className="min-h-screen antialiased">
        {/* 로그인 상태를 모든 화면에 나눠 줌 (지금은 바당 도우미만 씀) */}
        <AuthProvider>
          <Header />
          <main className="mx-auto w-full max-w-6xl px-4 pb-10 pt-6">{children}</main>
        </AuthProvider>
        {/* 모든 화면 맨 아래. pb-24 는 좁은 화면에서 하단 탭에 가리지 않게 하는 여백 */}
        <footer className="mx-auto w-full max-w-6xl border-t border-line px-4 pb-24 pt-5 text-xs text-muted md:pb-8">
          <p className="font-bold text-ink">{BRAND.disclaimer}</p>
          <p className="mt-1">{BRAND.disclaimerDetail}</p>
          <p className="mt-2 flex flex-wrap gap-x-3 gap-y-1">
            <span className="font-semibold text-ink">{OFFICIAL_LINKS.heading}</span>
            {OFFICIAL_LINKS.items.map((l) => (
              <a key={l.url} href={l.url} target="_blank" rel="noopener noreferrer" className="text-secondary hover:underline">
                {l.label}
              </a>
            ))}
          </p>
          <p className="mt-1">{BRAND.reference}</p>
          <p className="mt-2">
            <Link href="/privacy" className="font-semibold text-ink hover:underline">
              {PRIVACY_TEXT.link}
            </Link>
            <span aria-hidden="true"> · </span>
            <Link href="/account" className="hover:underline">
              {ACCOUNT_TEXT.link}
            </Link>
          </p>
        </footer>
      </body>
    </html>
  );
}
