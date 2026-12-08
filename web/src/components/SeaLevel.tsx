// 파도 단계 이름표. 잔잔 · 보통은 바다색, 높음은 돌색, 거침은 눈에 띄는 빨강으로 (바다 상태 칸 두 곳에서 같이 씀)
import { SEA_TEXT } from "@/lib/brand";
import type { WaveLevel } from "@/lib/sea";

const TONE: Record<WaveLevel, string> = {
  calm: "bg-primary/10 text-primary",
  moderate: "bg-primary/10 text-primary",
  high: "bg-jejustone/20 text-secondary",
  rough: "bg-heart text-white",
};

export function SeaLevel({ level }: { level: WaveLevel }) {
  return <span className={`rounded-md px-1.5 py-0.5 text-xs font-bold ${TONE[level]}`}>{SEA_TEXT.level[level]}</span>;
}
