// 바당 도우미 말풍선 하나. 내 말은 오른쪽, 도우미 답은 왼쪽에 장소 카드·코스 순서·참고 자료를 붙입니다.
import Link from "next/link";
import { ChevronRight, CloudOff, ExternalLink, MapPin } from "lucide-react";
import { courseLine, type ChatMessage } from "@/lib/chat";
import { CHAT_TEXT } from "@/lib/brand";

type Props = { message: ChatMessage; onRetry: () => void; canRetry: boolean };

export function ChatBubble({ message, onRetry, canRetry }: Props) {
  if (message.role === "user") {
    return (
      <div className="flex justify-end">
        <p className="max-w-[85%] whitespace-pre-wrap rounded-card rounded-br-sm bg-primary px-4 py-2.5 text-sm text-white">{message.text}</p>
      </div>
    );
  }

  if (message.failed) {
    // 무엇 때문에 못 받았는지에 따라 문구가 다릅니다 (무료 끝 · 속도 제한 · 키 · 로그인 · 서버/AI)
    const text = CHAT_TEXT.failures[message.failure ?? "down"];
    return (
      <div role="alert" className="max-w-[85%] space-y-2 rounded-card rounded-bl-sm border border-dashed border-line bg-surface px-4 py-3 text-sm">
        <p className="flex items-center gap-2 font-semibold">
          <CloudOff size={16} className="text-muted" aria-hidden="true" />
          {text.title}
        </p>
        <p className="text-muted">{text.hint}</p>
        {canRetry && (
          <button type="button" onClick={onRetry} className="rounded-pill bg-primary px-4 py-1.5 text-xs font-semibold text-white hover:bg-primary-dark">
            {CHAT_TEXT.retry}
          </button>
        )}
      </div>
    );
  }

  const places = message.places ?? [];
  return (
    <div className="max-w-[90%] space-y-3 rounded-card rounded-bl-sm border border-line bg-surface px-4 py-3 text-sm md:max-w-[80%]">
      <p className="whitespace-pre-wrap leading-relaxed">{message.text}</p>
      {places.length > 0 && (
        <div className="space-y-2">
          <p className="text-xs font-semibold text-secondary">{message.isCourse ? CHAT_TEXT.courseLabel : CHAT_TEXT.placesLabel}</p>
          {message.isCourse && <p className="text-xs text-muted">{courseLine(places)}</p>}
          <ul className="grid gap-2 sm:grid-cols-2">
            {places.map((p, i) => (
              <li key={p.id}>
                <Link
                  href={`/coast/${p.id}`}
                  className="flex items-center gap-2 rounded-card border border-line bg-sand px-3 py-2 hover:border-primary"
                >
                  <span className="flex size-6 shrink-0 items-center justify-center rounded-full bg-primary text-xs font-bold text-white">
                    {message.isCourse ? i + 1 : <MapPin size={13} aria-hidden="true" />}
                  </span>
                  <span className="min-w-0 flex-1">
                    <span className="block truncate font-semibold">{p.title}</span>
                    <span className="text-xs text-muted">
                      {p.kind} · {p.area}
                    </span>
                  </span>
                  <ChevronRight size={16} className="text-muted" aria-hidden="true" />
                </Link>
              </li>
            ))}
          </ul>
        </div>
      )}
      {/* 바뀌는 정보(운항·바다 날씨·운영 안내 …)는 공식 링크로 (서버가 고른 링크) */}
      {message.links && message.links.length > 0 && (
        <div className="space-y-1">
          <p className="text-xs font-semibold text-secondary">{CHAT_TEXT.linksLabel}</p>
          <div className="flex flex-wrap gap-2">
            {message.links.map((l) => (
              <a
                key={l.url}
                href={l.url}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 rounded-pill border border-line bg-sand px-3 py-1 text-xs font-semibold text-secondary hover:border-primary"
              >
                {l.label}
                <ExternalLink size={11} aria-hidden="true" />
              </a>
            ))}
          </div>
        </div>
      )}
      {message.sources && message.sources.length > 0 && (
        <p className="text-xs text-muted">
          {CHAT_TEXT.sourcesLabel}: {message.sources.join(" · ")}
        </p>
      )}
    </div>
  );
}
