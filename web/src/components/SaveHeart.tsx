"use client";

// 장소 기본 정보 옆 하트(♥) 버튼. 누르면 찜하고, 다시 누르면 풉니다. 로그인 전이면 구글 로그인부터.
import { Heart } from "lucide-react";
import { SAVED_TEXT } from "@/lib/brand";

type Props = { saved: boolean; loggedIn: boolean; error: string | null; onToggle: () => void };

export function SaveHeart({ saved, loggedIn, error, onToggle }: Props) {
  const label = !loggedIn ? SAVED_TEXT.loginToSave : saved ? SAVED_TEXT.saved : SAVED_TEXT.save;
  return (
    <div className="flex flex-col items-end gap-1">
      <button
        type="button"
        onClick={onToggle}
        aria-pressed={saved}
        className={`inline-flex items-center gap-1.5 rounded-pill border px-3 py-1.5 text-sm font-semibold transition-colors ${
          saved ? "border-secondary bg-secondary text-white" : "border-line bg-surface text-ink hover:border-secondary"
        }`}
      >
        <Heart size={16} aria-hidden="true" fill={saved ? "currentColor" : "none"} />
        {label}
      </button>
      {error && (
        <p role="alert" className="text-xs font-semibold text-secondary">
          {error}
        </p>
      )}
    </div>
  );
}
