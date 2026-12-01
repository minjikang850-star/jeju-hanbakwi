// 로딩 · 빈 결과 · 오류 — 모든 화면이 같은 모양으로 상태를 보여 주도록 모았습니다.
import { CloudOff, Loader2, SearchX } from "lucide-react";

/** 서버가 꺼졌거나 응답이 이상할 때. 화면이 죽지 않고 "다시 시도" 를 누를 수 있게 합니다. */
export function ErrorBox({ title, hint, onRetry }: { title: string; hint?: string; onRetry: () => void }) {
  return (
    <div role="alert" className="flex flex-col items-center gap-2 rounded-card border border-dashed border-line bg-surface px-6 py-12 text-center">
      <CloudOff size={32} className="text-muted" aria-hidden="true" />
      <p className="font-semibold">{title}</p>
      {hint && <p className="text-sm text-muted">{hint}</p>}
      <button type="button" onClick={onRetry} className="mt-2 rounded-pill bg-primary px-4 py-2 text-sm font-semibold text-white hover:bg-primary-dark">
        다시 시도
      </button>
    </div>
  );
}

export function Loading({ text = "불러오는 중이에요..." }: { text?: string }) {
  return (
    <div role="status" className="flex items-center justify-center gap-2 py-16 text-muted">
      <Loader2 className="animate-spin" size={20} aria-hidden="true" />
      {text}
    </div>
  );
}

export function Empty({ title, hint }: { title: string; hint?: string }) {
  return (
    <div className="flex flex-col items-center gap-2 py-16 text-center">
      <SearchX size={32} className="text-muted" aria-hidden="true" />
      <p className="font-semibold">{title}</p>
      {hint && <p className="text-sm text-muted">{hint}</p>}
    </div>
  );
}
