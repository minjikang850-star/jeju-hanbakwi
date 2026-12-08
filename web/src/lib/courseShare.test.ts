import { describe, expect, it } from "vitest";
import { COURSE_SHARE_DEFAULTS, courseSharePath, parseCourseShare, type CourseShare } from "./courseShare";

describe("추천 코스 공유 링크", () => {
  const full: CourseShare = {
    duration: "반나절",
    area: "서부",
    tastes: ["view", "food"],
    picked: ["노을", "카페"],
    companion: "연인과",
    variant: 2,
    mode: "walk",
  };

  it("조건을 주소에 담고, 다시 읽으면 같은 조건 (앱 test/course_share_test.dart 와 같은 주소)", () => {
    const path = courseSharePath(full);
    expect(path).toBe(
      "/coast/course?d=%EB%B0%98%EB%82%98%EC%A0%88&a=%EC%84%9C%EB%B6%80&t=view,food&tag=%EB%85%B8%EC%9D%84,%EC%B9%B4%ED%8E%98&w=%EC%97%B0%EC%9D%B8%EA%B3%BC&v=2&m=walk",
    );
    expect(parseCourseShare(path.split("?")[1])).toEqual(full);
  });

  it("기본값인 조건은 주소에서 빼고, 빈 주소는 기본값", () => {
    expect(courseSharePath(COURSE_SHARE_DEFAULTS)).toBe("/coast/course");
    expect(parseCourseShare("")).toEqual(COURSE_SHARE_DEFAULTS);
  });

  it("모르는 값·이상한 숫자는 버리고, 같은 태그는 한 번만", () => {
    const s = parseCourseShare("?d=사흘&a=부산&t=view,xx,view&tag=노을,,노을&w=누구&v=-3&m=plane");
    expect(s).toEqual({ ...COURSE_SHARE_DEFAULTS, tastes: ["view"], picked: ["노을"] });
    expect(parseCourseShare("v=1.5").variant).toBe(0);
    expect(parseCourseShare("v=99999").variant).toBe(999);
  });
});
