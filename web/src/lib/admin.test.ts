import { describe, expect, it } from "vitest";
import { changedFields, EMPTY_FILTER, EMPTY_FORM, formToBody, parseTags, replacePlace, toForm, type AdminPlace } from "./admin";

const PLACE: AdminPlace = {
  id: 7, title: "함덕해수욕장", kind: "해변", area: "동부", address: "제주시 조천읍", lat: 33.543, lng: 126.669,
  one_liner: "에메랄드빛 바다", tags: ["해수욕", "산책"], image_url: null, image_credit: null, image_source_url: null,
  hidden: false, source: "sample", updated_at: null,
};

describe("관리자 장소 입력 (docs/api.md 의 /admin/places)", () => {
  it("해시태그는 # 를 떼고 빈 것과 겹치는 것을 뺀다", () => {
    expect(parseTags(" #노을, 산책,, 노을 ,##해수욕 ")).toEqual(["노을", "산책", "해수욕"]);
    expect(parseTags("")).toEqual([]);
  });

  it("고칠 장소를 입력 칸으로 옮겼다가 그대로 보내면 같은 값이다", () => {
    const result = formToBody(toForm(PLACE));
    expect("body" in result && result.body).toMatchObject({ title: "함덕해수욕장", lat: 33.543, tags: ["해수욕", "산책"], image_url: null });
  });

  it("빈 좌표 · 빈 사진은 null 로 보낸다", () => {
    const result = formToBody({ ...EMPTY_FORM, title: " 새 포구 " });
    expect("body" in result && result.body).toMatchObject({ title: "새 포구", lat: null, lng: null, image_credit: null });
  });

  it("틀린 칸은 서버에 보내기 전에 알려 준다", () => {
    const result = formToBody({
      ...EMPTY_FORM, title: "  ", lat: "37.5", lng: "abc", image_url: "http://x.com/a.jpg",
      tags: Array.from({ length: 11 }, (_, i) => `t${i}`).join(","),
    });
    expect("errors" in result && Object.keys(result.errors).sort()).toEqual(["image_url", "lat", "lng", "tags", "title"]);
  });

  it("고치기는 바뀐 칸만 보낸다", () => {
    const result = formToBody({ ...toForm(PLACE), one_liner: "물빛이 고운 바다", tags: "산책, 해수욕" });
    if (!("body" in result)) throw new Error("검사 실패");
    expect(changedFields(PLACE, result.body)).toEqual({ one_liner: "물빛이 고운 바다", tags: ["산책", "해수욕"] });
    const same = formToBody(toForm(PLACE));
    if (!("body" in same)) throw new Error("검사 실패");
    expect(changedFields(PLACE, same.body)).toEqual({});
  });

  it("숨긴 곳은 '보이는 곳' 목록에서 빠지고, '전체' 목록에서는 바뀐 값으로 남는다", () => {
    const hidden = { ...PLACE, hidden: true };
    expect(replacePlace([PLACE], hidden, { ...EMPTY_FILTER, hidden: "false" })).toEqual([]);
    expect(replacePlace([PLACE], hidden, EMPTY_FILTER)).toEqual([hidden]);
  });
});
