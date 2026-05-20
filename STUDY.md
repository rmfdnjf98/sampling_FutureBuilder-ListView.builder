# Flutter 체크리스트 코드 학습 가이드

`lib/main.dart`는 **외부 API에서 할 일 목록을 받아와 체크리스트로 그려주는 Flutter 화면**입니다.
이 코드를 이해하기 위해 알아야 하는 핵심 개념을 코드와 1:1로 묶어 정리합니다.

---

## 1. StatefulWidget — "상태가 바뀌면 다시 그려지는 위젯"

[main.dart:16-22](lib/main.dart#L16-L22)

```dart
class ListSamplePage extends StatefulWidget { ... }
class _ListSamplePageState extends State<ListSamplePage> { ... }
```

- **왜 필요한가**: API 응답은 **시간이 지나야** 도착합니다. "로딩 중 → 데이터 도착 → 화면 변경"처럼 화면이 변해야 하니 `StatelessWidget`으로는 부족합니다.
- **구조**: `StatefulWidget`(껍데기) + `State`(실제 상태 + UI). 상태를 바꾸고 싶을 땐 `setState(() { ... })`를 호출하면 `build()`가 다시 실행됩니다 → [main.dart:68-70](lib/main.dart#L68-L70)의 "다시 시도" 버튼이 그 예시.

---

## 2. 비동기 (async / await / Future) — "기다려야 오는 값"

[main.dart:36-42](lib/main.dart#L36-L42)

```dart
Future<List<dynamic>> fetchTodos() async {
  final response = await _dio.get('...');
  return response.data as List<dynamic>;
}
```

- **`Future<T>`**: "지금은 없지만, 나중에 T 타입 값이 올 거야"라는 약속(Promise).
- **`async`**: 이 함수 안에서 `await` 쓰겠다는 선언.
- **`await`**: Future가 끝날 때까지 기다린 뒤 결과값을 꺼냄. (UI는 안 멈춤 — 이벤트 루프가 계속 돔)
- **`late`** ([main.dart:26](lib/main.dart#L26)): "선언만 먼저, 값은 나중에 한 번 채울게"라는 표시. `initState`에서 채우는 패턴에 자주 사용.

---

## 3. initState — "화면이 처음 만들어질 때 한 번"

[main.dart:28-33](lib/main.dart#L28-L33)

```dart
@override
void initState() {
  super.initState();
  _future = fetchTodos();
}
```

- 위젯이 만들어진 직후 **딱 한 번** 실행되는 라이프사이클 메서드.
- 여기서 API 호출을 시작해 `_future`에 결과(약속)를 담아둡니다.
- 주의: `build()` 안에서 직접 `fetchTodos()`를 부르면 **매번 재호출되는 무한 루프**가 됩니다. 그래서 `initState`에서 한 번만 만들고, `build`에선 그 Future를 "구독"만 합니다.

---

## 4. Dio — "HTTP 요청 라이브러리"

[main.dart:23](lib/main.dart#L23), [main.dart:37-39](lib/main.dart#L37-L39)

```dart
final Dio _dio = Dio();
final response = await _dio.get('https://jsonplaceholder.typicode.com/todos');
```

- Flutter 기본 `http` 패키지보다 **인터셉터, 타임아웃, JSON 자동 파싱** 등이 풍부해 실무에서 많이 씁니다.
- `response.data`는 **자동으로 JSON → Dart 객체(List/Map)** 로 파싱돼 있습니다. 그래서 별도 `jsonDecode` 호출이 없습니다.
- `as List<dynamic>`: "런타임에 이 값을 List로 취급하겠다"는 **타입 캐스팅**.

---

## 5. FutureBuilder — "Future의 상태에 따라 다른 위젯을 그려주는 위젯"

[main.dart:48-111](lib/main.dart#L48-L111)

```dart
FutureBuilder<List<dynamic>>(
  future: _future,
  builder: (context, snapshot) { ... },
)
```

이게 이 코드의 **심장**입니다. `snapshot` 하나로 3가지 상태를 분기:

| 상태 | 체크 방법 | 코드 위치 |
|------|----------|-----------|
| ① 로딩 중 | `snapshot.connectionState == ConnectionState.waiting` | [main.dart:52-54](lib/main.dart#L52-L54) |
| ② 에러 | `snapshot.hasError` | [main.dart:57-77](lib/main.dart#L57-L77) |
| ③ 성공 | `snapshot.data!` 사용 | [main.dart:80](lib/main.dart#L80) |

- `snapshot.data!` 의 `!`는 **null이 아니라고 단언**(non-null assertion). 위에서 waiting/error를 다 걸렀으니 안전.

---

## 6. ListView.builder — "스크롤되는 만큼만 그리는 효율적인 리스트"

[main.dart:87-109](lib/main.dart#L87-L109)

```dart
ListView.builder(
  itemCount: todos.length,
  itemBuilder: (context, index) { return ListTile(...); },
)
```

- `ListView(children: [...])`로 한꺼번에 그리면 1000개 항목을 전부 만들어 메모리 낭비.
- `.builder`는 **화면에 보이는 것만** `itemBuilder`로 그려주는 lazy 방식. API에서 받은 데이터가 클 때 필수.

---

## 7. ListTile — "Material 디자인의 표준 리스트 한 줄"

[main.dart:91-107](lib/main.dart#L91-L107)

- `leading`(왼쪽 아이콘), `title`(메인 텍스트), `subtitle`(보조 텍스트), `onTap`(탭 콜백) 구조.
- 체크 상태에 따라 아이콘과 색을 바꾸는 부분 → **삼항 연산자(`?:`)** 활용:

```dart
todo['completed'] == true ? Icons.check_circle : Icons.radio_button_unchecked
```

---

## 8. setState로 재시도하는 패턴

[main.dart:67-71](lib/main.dart#L67-L71)

```dart
setState(() {
  _future = fetchTodos(); // 새로운 Future를 만들어서 교체
});
```

- 핵심: **Future 자체를 새 것으로 교체**해야 `FutureBuilder`가 다시 처음부터 (loading → data) 흐름을 탑니다.
- `setState`는 "상태가 바뀌었으니 다시 그려"라고 Flutter에 알리는 트리거.

---

## 9. ScaffoldMessenger + SnackBar — "하단에 잠깐 뜨는 알림"

[main.dart:103-105](lib/main.dart#L103-L105)

- 탭 피드백을 주는 표준 방법. `context`로 가장 가까운 `Scaffold`를 찾아 메시지를 띄웁니다.

---

## 학습 순서 추천

1. **Dart 비동기**: `Future`, `async`, `await` (이게 안 잡히면 다음이 다 어려움)
2. **위젯 트리 / StatelessWidget vs StatefulWidget**
3. **State 라이프사이클**: `initState`, `build`, `setState`
4. **FutureBuilder 패턴** (위 4가지가 합쳐진 응용)
5. **ListView.builder**로 동적 리스트 렌더링
6. **Dio**로 실제 API 통신

이 코드 하나에 1~6이 다 들어있어서, 라인별로 "이 줄은 어떤 개념?"을 짚어가며 읽으면 빠르게 익숙해집니다.
