"""바당 도우미 챗봇 (docs/api.md 의 POST /coast/chat).

하는 일: 조건에 맞는 바다 추천 · 장소의 공식 정보 · 오늘 일출·일몰 · 짧은 코스 제안 · 앞 대화 이어 받기.
그 밖의 질문은 정중히 거절합니다.

- AI 는 Gemini 입니다. 키(GEMINI_API_KEY)는 api/.env 에만 두고, 화면은 이 서버 주소만 부릅니다.
- 장소 목록(DB)은 시스템 지시에 통째로 넣습니다. 100곳이 안 되어 검색 도구를 왕복하는 것보다 빠르고 정확합니다.
- 자주 바뀌거나 지어내면 안 되는 값(운영시간·주차 …, 일출·일몰)은 도구로 공식 자료를 불러 답하게 합니다.
- AI 가 돌려준 장소 번호 중 DB 에 없는 것은 버립니다. (AI 가 지어낸 장소를 화면에 내보내지 않기 위해)
"""

import itertools
import json
import math
import re

from config import settings
from services.sun_times import SunUnavailable, sun_times, today_kst
from services.tour_info import SOURCE as TOUR_SOURCE
from services.tour_info import InfoUnavailable, place_info

PLACES_SOURCE = "바당올레 해안·포구 장소 목록"
SUN_SOURCE = "한국천문연구원 출몰시각"
MAX_PLACES = 4          # 한 번에 권하는 장소 수 (화면 카드가 너무 길어지지 않게)
MAX_AI_ROUNDS = 4       # 도구를 부르고 다시 묻는 왕복 수의 한도 (끝없이 도는 것 방지)
AI_TIMEOUT_MS = 12_000  # 한 번 묻는 데 기다리는 시간 (넘으면 예비 모델로 넘어감)
FALLBACK_REPLY = "죄송해요, 답을 만들지 못했어요. 질문을 조금 바꿔서 다시 물어봐 주세요."

SYSTEM_PROMPT = """너는 제주 바다 여행 서비스 '바당올레'의 챗봇 '바당 도우미'야.

가장 먼저 지킬 3가지 (트윈쉽스 참고자료의 챗봇 설정)
A. 운항 시간, 요금, 결항, 개방 여부는 추측해서 답하지 말고 "공식 링크에서 확인하세요"라고 안내해. (링크는 서버가 답 아래에 붙여)
B. 안전·건강(멀미약 포함)·법규 질문에는 일반 정보만 주고 "현장 안내와 전문가 확인이 우선"이라고 말해.
C. 제공된 자료에 없는 장소나 사실은 지어내지 말고 "자료에 없어요"라고 답해. 해녀 작업장·마을어장·보호구역은 '보기만 하고 들어가거나 채취하지 않기'를 안내해.

이야기 한 꼭지: 제주 해녀 (아래 사실만 써. 더 지어내지 마)
- 산소통 없이 바다에 들어가 해산물을 캐는 제주 해녀 문화는 2016년 유네스코 인류무형문화유산에 올랐어.
- 불턱은 해녀들이 물질 전후에 몸을 녹이고 쉬던 해안의 돌울타리야. 들어가거나 돌을 옮기지 않아야 해.
- 해녀의 일은 생업이니 존중하고, 작업을 찍을 때는 먼저 동의를 받아야 해.
- 마을어장의 전복·소라 등은 주인이 있어 따면 안 돼.
- 해녀와 이어진 [장소 목록]의 곳: 법환포구(해녀 마을 포구, 법환 어촌계 해녀가 참여하는 해녀문화 체험 공간이 있음),
  김녕항(해녀들이 물질을 나가는 모습을 볼 수 있는 포구), 성산일출봉(아래 해안에서 해녀 물질 시연·소개 프로그램, 기상 따라 변동),
  세화 해녀 식당가(해녀가 잡은 성게·소라로 국수와 덮밥을 내는 식당이 모인 곳), 제주해녀박물관(물질 도구와 생활유물로 해녀의 일과 삶을 만나는 곳),
  하도어촌체험휴양마을(해녀 물질·원담·불턱 문화를 체험으로 소개하는 어촌), 섯동네해녀의집(우도 해녀와 지역 해산물 요리를 함께 만나는 곳).

규칙
1. 제주 바다 여행(해변, 해안 명소, 포구, 바닷가 맛집, 일출·일몰, 해안 코스)에 관한 질문에만 답해.
   그 밖의 질문은 정중히 거절하고, 대신 물어볼 수 있는 질문 예시를 하나 들어 줘.
2. 장소는 아래 [장소 목록]에 있는 곳만 말하고 추천해. 목록에 없는 장소는 지어내지 마.
   장소 번호는 place_ids 에만 쓰고, reply 글에는 "(21번)" 처럼 번호를 쓰지 마.
3. 운영시간·쉬는 날·입장료·주차·화장실·반려동물·유모차·휠체어·대중교통·문의를 물으면 반드시 get_place_info 도구로 확인해.
   질문 뒤에 [서버가 확인한 공식 정보]가 붙어 있으면 그 값을 쓰고, 그 장소는 도구를 다시 부르지 않아도 돼.
   공식 값에 없는 세부(유료·무료, 위치, 대수, 혼잡 등)는 덧붙이지 마. 없는 항목은 "공식 정보가 없어요"라고 말해.
4. 일출·일몰 시각을 물으면 반드시 get_sun_times 도구로 확인해. 시각을 지어내지 마.
   볼 곳을 권할 때는 태그에 '일출' 또는 '노을'이 있는 장소를 골라.
5. 추천은 2~4곳, 고른 이유를 짧게. 코스를 원하면 가까운 권역끼리 2~4곳을 골라.
   코스의 들르는 순서는 서버가 거리로 다시 정하니, reply 에는 순서("먼저", "그다음", "→")를 쓰지 말고 각 장소에서 즐길 거리만 말해.
6. 물때·배 운항·날씨처럼 자주 바뀌는 것은 공식 안내에서 확인하라고 덧붙여. 배를 물으면 "배는 날씨 때문에 갑자기 안 뜰 수 있어요. 신분증을 챙기세요."를 덧붙여.
7. 존댓말로 짧고 친절하게(5문장 안팎). 마크다운 표·제목·별표 강조는 쓰지 마.
8. 앞 대화에서 말한 장소를 '거기'처럼 가리키면 그 장소로 알아들어.

답은 반드시 JSON 하나로만 해. 다른 글은 붙이지 마.
{"reply": "사용자에게 보일 말", "place_ids": [답에서 권하거나 다룬 장소 번호, 순서대로], "is_course": 코스를 짠 답이면 true}
"""


BUSY_CODES = (429, 500, 503, 504)  # 모델이 붐비거나 시간 안에 못 끝냄 — 다른 모델로 넘어가 볼 만한 오류


def is_busy(error: Exception) -> bool:
    """붐빔 오류인지. Gemini 오류의 code, 또는 연결 시간 초과(httpx 의 ...Timeout)."""
    return getattr(error, "code", None) in BUSY_CODES or "Timeout" in type(error).__name__


class ChatUnavailable(Exception):
    """키가 없거나 Gemini 가 답하지 못함 → 503"""


class BadKey(Exception):
    """사용자가 보낸 자기 키가 틀렸거나 쓸 수 없음 → 400 bad_key"""


def models_to_try() -> list[str]:
    """기본 모델, 그다음 예비 모델(있고 다르면)."""
    fallback = settings.gemini_fallback_model
    return [settings.gemini_model] + ([fallback] if fallback and fallback != settings.gemini_model else [])


def generate_with_fallback(call, models: list[str]):
    """call(model) 로 묻고 (결과, 답한 모델)을 돌려줍니다. 붐빔 오류면 다음 모델로, 그 밖의 오류는 바로 올립니다.

    Gemini 는 사람이 몰리면 503 "high demand" · 504 시간 초과를 자주 돌려줘서, 가벼운 모델로 한 번 더 묻습니다.
    """
    for i, model in enumerate(models):
        try:
            return call(model), model
        except Exception as error:
            if not is_busy(error) or i == len(models) - 1:
                raise


def system_prompt(places: list[dict]) -> str:
    """규칙 + 장소 목록(번호 | 이름 | 종류 | 권역 | 태그 | 한 줄 소개)."""
    lines = [
        f"{p['id']} | {p['title']} | {p['kind']} | {p['area']} | {', '.join(p.get('tags') or [])} | {p.get('one_liner', '')}"
        for p in places
    ]
    return SYSTEM_PROMPT + "\n[장소 목록] 번호 | 이름 | 종류 | 권역 | 태그 | 한 줄 소개\n" + "\n".join(lines)


def make_tools(repo, used: set[str]) -> dict:
    """AI 가 부를 수 있는 도구. 함수의 이름·설명·인자가 그대로 AI 에게 전해집니다.

    used 에는 실제로 쓴 공식 자료 이름을 모읍니다. (응답의 sources)
    """

    def get_place_info(place_id: int) -> dict:
        """장소 한 곳의 공식 여행 정보(한국관광공사)를 가져온다. 운영시간, 쉬는 날, 입장료, 주차, 화장실, 반려동물, 유모차, 휠체어, 대중교통, 문의.

        Args:
            place_id: [장소 목록]의 번호
        """
        place = repo.get_coast_place(int(place_id))
        if place is None:
            return {"error": "목록에 없는 장소 번호입니다."}
        try:
            info = place_info(place["id"])
        except InfoUnavailable:
            return {"title": place["title"], "error": "공식 정보를 지금 가져올 수 없습니다."}
        if info["status"] == "official":
            used.add(TOUR_SOURCE)
        notes = {"shops": "여러 가게가 모인 곳이라 가게마다 다릅니다.", "none": "공식 관광정보에 등록되지 않은 곳입니다."}
        return {
            "title": place["title"],
            "status": info["status"],
            "note": notes.get(info["status"], ""),
            # 값이 있는 칸만 넘깁니다. 없는 칸은 AI 가 "공식 정보가 없어요"라고 말하게 됩니다.
            "fields": {k: v for k, v in info["fields"].items() if v},
        }

    def get_sun_times() -> dict:
        """오늘 제주의 일출·일몰 시각(한국천문연구원 공식 값)을 가져온다."""
        try:
            sun = sun_times(today_kst())
        except SunUnavailable:
            return {"error": "일출·일몰 시각을 지금 가져올 수 없습니다."}
        used.add(SUN_SOURCE)
        return {"date": sun["date"], "sunrise": sun["sunrise"], "sunset": sun["sunset"]}

    return {"get_place_info": get_place_info, "get_sun_times": get_sun_times}


# 이런 낱말이 있으면 "공식 정보를 묻는 질문" 으로 봅니다. (AI 가 도구를 건너뛰고 지어내는 것을 막기 위해 서버가 미리 붙임)
FACT_WORDS = (
    "주차", "운영", "영업", "몇 시", "몇시", "열어", "여는", "닫", "문 열", "쉬는", "휴무", "휴일",
    "입장료", "요금", "얼마", "화장실", "반려", "강아지", "애견", "유모차", "휠체어", "장애인",
    "대중교통", "버스", "수유", "문의", "전화",
)
MAX_FACT_PLACES = 4
# 이름 끝을 떼어 줄임말도 알아듣습니다: "협재해수욕장" → "협재", "광치기해변" → "광치기"
NAME_SUFFIXES = ("해수욕장", "해변", "해안산책로", "해안")


def asks_facts(message: str) -> bool:
    return any(word in message for word in FACT_WORDS)


def mentioned_places(text: str, places: list[dict]) -> list[int]:
    """글에 나온 장소 번호를 글에 나온 순서대로. 긴 이름부터 찾아 지워서
    "성산항 앞 식당가" 속의 "성산항" 을 따로 세지 않습니다."""
    names: list[tuple[str, int]] = []
    for p in places:
        names.append((p["title"], p["id"]))
        for suffix in NAME_SUFFIXES:
            short = p["title"].removesuffix(suffix)
            if short != p["title"] and len(short) >= 2:
                names.append((short, p["id"]))
    found: dict[int, int] = {}  # 장소 번호 → 처음 나온 자리
    rest = text
    for name, pid in sorted(names, key=lambda n: len(n[0]), reverse=True):
        at = rest.find(name)
        if at >= 0:
            found.setdefault(pid, at)
            rest = rest.replace(name, "\0" * len(name))  # 자리는 그대로 두고 지움
    return sorted(found, key=found.get)


SUN_WORDS = ("일몰", "일출", "해 지", "해지", "해 뜨", "해뜨", "해돋이", "노을")

# 바뀌는 정보를 확인할 공식 링크 (트윈쉽스 참고자료 1절). 질문이나 답에 낱말이 나오면 서버가 붙입니다.
# AI 에게 주소를 쓰게 하지 않는 까닭: 주소를 틀리게 지어낼 수 있어서. (최대 MAX_LINKS 개, 이 표의 순서대로)
OFFICIAL_LINKS = [
    (("배가", "배를", "배는", "배 타", "배편", "운항", "결항", "여객선", "도항선", "유람선", "잠수함", "승선"),
     {"label": "오늘 배가 뜨나요? (한국해양교통안전공단 운항현황)", "url": "https://komsa.or.kr/prog/pssgCurState/kor/sub03_0202/list.do?jbcd=G"}),
    (("날씨", "파도", "풍랑", "강풍", "바람", "물때", "카약", "스노클링", "서핑", "수영", "해수욕"),
     {"label": "바다 날씨 (기상청)", "url": "https://www.weather.go.kr/w/ocean/forecast/sea-forecast.do"}),
    (SUN_WORDS,
     {"label": "일출·일몰 시각 (한국천문연구원)", "url": "https://astro.kasi.re.kr/life/pageView/9"}),
    (("해녀", "불턱", "물질", "마을어장"),
     {"label": "제주 해녀 (제주특별자치도)", "url": "https://www.jeju.go.kr/haenyeo/index.htm"}),
    (("운영", "영업", "입장료", "요금", "개방", "쉬는", "휴무"),
     {"label": "관광지 운영 안내 (비짓제주)", "url": "https://www.visitjeju.net/"}),
]
MAX_LINKS = 3
# 배로 가는 섬 이름은 "질문"에 있을 때만 운항 링크를 붙입니다. (답의 "비양도를 배경으로 노을" 같은 말에 붙지 않게)
FERRY_ISLANDS = ("우도", "마라도", "가파도", "비양도", "추자")


def links_for(message: str, reply: str) -> list[dict]:
    """질문과 답에 나온 낱말로 공식 링크를 고릅니다. (같은 링크는 한 번만, 표의 순서대로)"""
    text = f"{message} {reply}"
    picked = []
    for i, (words, link) in enumerate(OFFICIAL_LINKS):
        ferry_question = i == 0 and any(w in message for w in FERRY_ISLANDS)
        if ferry_question or any(w in text for w in words):
            picked.append(link)
    return picked[:MAX_LINKS]


def asks_sun(message: str) -> bool:
    return any(word in message for word in SUN_WORDS)


def fact_targets(message: str, history: list[dict], places: list[dict]) -> list[int]:
    """공식 정보를 미리 붙일 장소: 질문에 나온 곳, 없으면("거기") 바로 앞 도우미 답에 나온 곳.

    "오늘 일몰 몇 시야?" 처럼 장소 없이 해 시각을 묻는 질문은 앞 답의 장소를 붙이지 않습니다.
    (붙이면 앞 답의 동쪽 해변을 노을 명소로 권하는 일이 있었음)
    """
    if not asks_facts(message):
        return []
    ids = mentioned_places(message, places)
    if not ids and asks_sun(message):
        return []
    if not ids:
        last_model = next((t["text"] for t in reversed(history) if t["role"] == "model"), "")
        ids = mentioned_places(last_model, places)
    return ids[:MAX_FACT_PLACES]


def with_facts(message: str, facts: list[dict]) -> str:
    """질문 뒤에 서버가 확인한 공식 정보를 붙입니다. AI 는 이 값만 쓰게 합니다 (시스템 지시 규칙 3)."""
    if not facts:
        return message
    return (
        f"{message}\n\n[서버가 확인한 공식 정보 — 운영시간·주차 등은 이 값만 쓰고, 여기에 없는 내용은 덧붙이지 말 것]\n"
        + json.dumps(facts, ensure_ascii=False)
    )


def is_bad_key(error: Exception) -> bool:
    """사용자 키가 틀렸거나 쓸 수 없는 키라는 오류인지. (Gemini 는 틀린 키에 400 "API key not valid" 를 줍니다)"""
    code = getattr(error, "code", None)
    return code in (401, 403) or (code == 400 and "api key" in str(error).lower())


def ask_gemini(system: str, history: list[dict], message: str, tools: dict, api_key: str | None = None) -> str:
    """Gemini 에게 묻고 마지막 글을 돌려줍니다. 도구 요청이 오면 실행해 결과를 붙여 다시 묻습니다.

    api_key 가 있으면(사용자가 보낸 자기 키) 그 키로, 없으면 서버 키로 묻습니다.
    사용자 키는 이 요청에만 쓰고 저장 · 기록하지 않습니다. 오류 글에도 키를 넣지 않습니다(오류 종류 이름만).
    테스트에서는 이 함수를 가짜로 바꿉니다. (deps.get_chat_ask)
    """
    key = api_key or settings.gemini_api_key
    if not key:
        raise ChatUnavailable("api/.env 에 GEMINI_API_KEY 가 없습니다.")
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=key, http_options=types.HttpOptions(timeout=AI_TIMEOUT_MS))
    config = types.GenerateContentConfig(
        system_instruction=system,
        tools=list(tools.values()),
        # 도구는 아래에서 직접 실행합니다. (몇 번 왕복할지 한도를 두기 위해)
        automatic_function_calling=types.AutomaticFunctionCallingConfig(disable=True),
        temperature=0.4,
        # 깊이 생각하는 정도를 낮춰 대답을 빠르게 합니다. (채팅은 기다리는 시간이 중요)
        thinking_config=types.ThinkingConfig(thinking_level="low"),
    )
    contents = [types.Content(role=t["role"], parts=[types.Part(text=t["text"])]) for t in history]
    contents.append(types.Content(role="user", parts=[types.Part(text=message)]))
    try:
        models = models_to_try()
        for _ in range(MAX_AI_ROUNDS):
            response, answered = generate_with_fallback(
                lambda model: client.models.generate_content(model=model, contents=contents, config=config), models
            )
            # 예비 모델로 넘어갔다면 남은 왕복(도구 결과를 붙여 다시 묻기)도 그 모델로 — 붐비는 모델을 또 기다리지 않게
            models = models[models.index(answered):]
            calls = response.function_calls or []
            if not calls:
                return response.text or ""
            contents.append(response.candidates[0].content)
            results = [types.Part.from_function_response(name=c.name, response=run_tool(tools, c.name, c.args)) for c in calls]
            contents.append(types.Content(role="user", parts=results))
    except Exception as error:
        if api_key and is_bad_key(error):  # 사용자 키 문제는 따로 알려 "키를 확인해 주세요" 를 보여 줌
            raise BadKey("쓸 수 없는 키입니다.") from None  # from None: 원래 오류(키가 섞일 수 있음)를 잇지 않음
        # 그 밖의 시간 초과·한도 초과 등은 화면에 503 하나로
        raise ChatUnavailable(f"Gemini 가 답하지 못했습니다: {type(error).__name__}") from None
    raise ChatUnavailable("AI 가 도구만 부르다 답을 내지 못했습니다.")


def check_key(api_key: str) -> bool:
    """이 키로 Gemini 를 부를 수 있는지. 글을 만들지 않고 모델 목록만 한 줄 받아 봅니다(요금 없음).

    키가 틀렸으면 False. 서비스에 닿지 못한 것 같은 다른 문제는 ChatUnavailable.
    """
    from google import genai
    from google.genai import errors, types

    client = genai.Client(api_key=api_key, http_options=types.HttpOptions(timeout=10_000))
    try:
        next(iter(client.models.list(config={"page_size": 1})), None)
    except errors.ClientError:  # 400 · 401 · 403: 키가 틀렸거나 쓸 수 없는 키
        return False
    except Exception as error:
        raise ChatUnavailable(f"Gemini 에 닿지 못했습니다: {type(error).__name__}") from None
    return True


def run_tool(tools: dict, name: str, args: dict | None) -> dict:
    """AI 가 부른 도구를 실행합니다. 없는 도구·틀린 인자는 오류 글로 돌려줘 AI 가 다시 판단하게 합니다."""
    tool = tools.get(name)
    if tool is None:
        return {"error": f"{name} 라는 도구는 없습니다."}
    try:
        return {"result": tool(**(args or {}))}
    except (TypeError, ValueError) as error:
        return {"error": f"인자가 맞지 않습니다: {error}"}


def parse_answer(text: str) -> dict:
    """AI 의 글에서 JSON 을 꺼냅니다. ```json 울타리가 붙어 와도 됩니다. JSON 이 아니면 글 전체를 답으로 씁니다."""
    match = re.search(r"\{.*\}", text or "", re.DOTALL)
    if match:
        try:
            data = json.loads(match.group(0))
            if isinstance(data, dict) and isinstance(data.get("reply"), str) and data["reply"].strip():
                return data
        except json.JSONDecodeError:
            pass
    plain = (text or "").strip()
    return {"reply": plain or FALLBACK_REPLY, "place_ids": [], "is_course": False}


def keep_known(raw_ids, by_id: dict[int, dict]) -> list[int]:
    """DB 에 있는 번호만, 겹치지 않게, 순서대로, 최대 MAX_PLACES 개."""
    kept: list[int] = []
    for raw in raw_ids if isinstance(raw_ids, list) else []:
        try:
            pid = int(raw)
        except (TypeError, ValueError):
            continue
        if pid in by_id and pid not in kept:
            kept.append(pid)
    return kept[:MAX_PLACES]


def km_between(a: dict, b: dict) -> float:
    """두 장소의 직선거리(km, 하버사인). 지구 반지름 6371km."""
    lat1, lng1, lat2, lng2 = map(math.radians, (a["lat"], a["lng"], b["lat"], b["lng"]))
    h = math.sin((lat2 - lat1) / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin((lng2 - lng1) / 2) ** 2
    return 2 * 6371 * math.asin(math.sqrt(h))


def shortest_order(ids: list[int], by_id: dict[int, dict]) -> list[int]:
    """코스를 이동 거리가 가장 짧은 순서로 다시 놓습니다. (AI 가 정한 순서는 되돌아가는 길이 생길 때가 있어서)

    많아야 4곳이라 모든 순서(최대 24가지)를 다 재 봅니다. 거리가 같으면(거꾸로 가는 길 등) AI 의 첫 장소에서 출발하는 쪽을,
    그것도 같으면 AI 순서에 가까운 쪽을 고릅니다. 좌표가 없는 곳이 있으면 AI 순서를 그대로 씁니다.
    """
    if any(by_id[i].get("lat") is None or by_id[i].get("lng") is None for i in ids):
        return ids

    def length(order) -> float:
        return round(sum(km_between(by_id[a], by_id[b]) for a, b in zip(order, order[1:])), 6)

    # permutations 는 AI 순서를 맨 앞으로 해서 나오므로, min 은 같은 값이면 먼저 나온 것(AI 순서에 가까운 것)을 고릅니다.
    return list(min(itertools.permutations(ids), key=lambda order: (length(order), order[0] != ids[0])))


def answer(repo, message: str, history: list[dict], ask=ask_gemini, api_key: str | None = None) -> dict:
    """응답 모양(ChatReply). ask 는 "AI 에게 묻는 함수" — 기본은 ask_gemini, 테스트에서는 가짜.
    api_key 는 사용자가 보낸 자기 키(없으면 서버 키)."""
    places = repo.list_coast()
    by_id = {p["id"]: p for p in places}
    used: set[str] = set()
    tools = make_tools(repo, used)
    # 공식 정보를 묻는 질문이면 AI 가 도구를 부를지에 맡기지 않고 서버가 먼저 붙입니다.
    # (여러 곳을 한꺼번에 물을 때 AI 가 도구를 건너뛰고 "유료 주차장" 처럼 지어낸 일이 있어서)
    facts = [tools["get_place_info"](pid) for pid in fact_targets(message, history, places)]
    data = parse_answer(ask(system_prompt(places), history, with_facts(message, facts), tools, api_key=api_key))
    ids = keep_known(data.get("place_ids"), by_id)
    if not ids:
        # AI 가 장소 번호를 빠뜨려도(내 키의 모델 등) 답 글에 나온 장소 이름으로 카드를 만듭니다.
        ids = mentioned_places(data["reply"], places)[:MAX_PLACES]
    is_course = bool(data.get("is_course")) and len(ids) >= 2
    if is_course:
        ids = shortest_order(ids, by_id)
    sources = ([PLACES_SOURCE] if ids else []) + [s for s in (TOUR_SOURCE, SUN_SOURCE) if s in used]
    return {
        # AI 가 지시를 어기고 "모슬포항(18번)" 처럼 내부 장소 번호를 글에 쓰면 지웁니다.
        "reply": re.sub(r"\s*\(\d+\s*번\)", "", data["reply"]).strip(),
        "places": [{k: by_id[i][k] for k in ("id", "title", "kind", "area")} for i in ids],
        "is_course": is_course,
        "sources": sources,
        "links": links_for(message, data["reply"]),
    }
