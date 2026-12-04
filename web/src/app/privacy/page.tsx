// 개인정보 처리방침 (원문 docs/privacy.md). 로그인 동의 창의 "처리방침 전문 보기"와 모든 화면 아래 링크가 이 화면으로 옵니다.
import type { Metadata } from "next";
import { PRIVACY_TEXT as T } from "@/lib/brand";

export const metadata: Metadata = { title: T.pageTitle };

export default function PrivacyPage() {
  return (
    <article className="mx-auto max-w-3xl space-y-6">
      <header className="space-y-1">
        <h1 className="text-3xl font-extrabold">{T.pageTitle}</h1>
        <p className="text-sm text-muted">{T.effective}</p>
        <p className="rounded-card bg-sand px-4 py-3 text-sm">{T.notice}</p>
      </header>
      {T.sections.map((section) => (
        <section key={section.heading} className="space-y-2">
          <h2 className="text-lg font-bold">{section.heading}</h2>
          {section.table && (
            <div className="overflow-x-auto">
              <table className="w-full border-collapse text-left text-sm">
                <thead>
                  <tr className="bg-sand">
                    {section.table.head.map((h) => (
                      <th key={h} className="border border-line px-3 py-2 font-bold">
                        {h}
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {section.table.rows.map((row) => (
                    <tr key={row[0]}>
                      {row.map((cell, i) => (
                        <td key={i} className="border border-line px-3 py-2 align-top">
                          {cell}
                        </td>
                      ))}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
          {section.paragraphs?.map((p) => (
            <p key={p} className="text-sm leading-relaxed">
              {p}
            </p>
          ))}
        </section>
      ))}
    </article>
  );
}
