"use client";

// 오늘의 바당 추천 — 메인의 사진 카드를 누르면 오는 화면. 지금 상황 · 추천 이유와 장소 카드를 모두 보여 줍니다.
import Link from "next/link";
import { ChevronLeft, Sparkles } from "lucide-react";
import { CoastCard } from "@/components/CoastCard";
import { Empty } from "@/components/States";
import { TodayStatus, TodaySituation } from "@/components/TodayPick";
import { useTodayPick } from "@/hooks/useTodayPick";
import { TODAY_TEXT as T } from "@/lib/brand";

export default function TodayPage() {
  const { pick, status, retry } = useTodayPick();

  return (
    <div className="space-y-6">
      <Link href="/" className="inline-flex items-center gap-0.5 text-sm font-semibold text-primary hover:underline">
        <ChevronLeft size={16} aria-hidden="true" />
        {T.back}
      </Link>
      <header className="space-y-1">
        <p className="flex items-center gap-1 text-xs font-bold text-primary">
          <Sparkles size={14} aria-hidden="true" />
          {T.eyebrow}
        </p>
        <h1 className="text-2xl font-extrabold md:text-3xl">{status === "ready" && pick ? pick.theme.title : T.heading}</h1>
      </header>

      {status !== "ready" || !pick ? (
        <TodayStatus status={status === "loading" ? "loading" : "error"} retry={retry} />
      ) : (
        <>
          <div className="rounded-card bg-primary/10 p-4">
            <TodaySituation pick={pick} onTint />
          </div>
          {pick.places.length === 0 ? (
            <Empty title={T.empty} />
          ) : (
            <ul className="grid grid-cols-1 gap-4 min-[480px]:grid-cols-2 md:grid-cols-3">
              {pick.places.map((p) => (
                <li key={p.id}>
                  <CoastCard place={p} />
                </li>
              ))}
            </ul>
          )}
          <p className="text-xs text-muted">
            {T.sourcePrefix} {pick.sources.join(" · ")}
          </p>
        </>
      )}
    </div>
  );
}
