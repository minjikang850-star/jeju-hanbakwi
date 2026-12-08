"use client";

// 코스 지도를 "브라우저에서만" 불러오는 얇은 껍데기. (Leaflet 은 서버에서 실행하면 오류가 납니다)
import dynamic from "next/dynamic";

export const CourseMapView = dynamic(() => import("./CourseMap"), {
  ssr: false,
  loading: () => (
    <div role="status" className="flex h-full items-center justify-center bg-sand text-sm text-muted">
      지도를 불러오는 중이에요...
    </div>
  ),
});
