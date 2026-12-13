# Sunshine Mac Virtual Display for Android

안드로이드 폰(갤럭시 폴드, 플립 포함)에서 [Sunshine](https://github.com/SunshineStream/Sunshine)과 [Artemis](https://github.com/ClassicOldSong/moonlight-android) 또는 [Moonlight](https://github.com/moonlight-stream/moonlight-android)로 맥을 쓸 때 필요한 화면 설정을 자동으로 해줍니다.

[English README](README.md)

<p>
  <img src="docs/fold-unfolded.jpg" width="49%" alt="펼친 갤럭시 Z 폴드8에 1224x924 맥 화면이 보이는 모습">
  <img src="docs/fold-folded.jpg" width="49%" alt="같은 세션을 접은 폴드8로 보는 모습">
</p>

집에 있는 맥북 프로를 갤럭시 Z 폴드8로 쓰는 모습입니다. 왼쪽은 펼친 화면에 맞춘 1224×924 맥 화면이고, 오른쪽은 같은 세션을 접어서 보는 모습입니다.

<p>
  <a href="docs/demo.mp4?raw=true"><img src="docs/demo-poster.jpg" width="100%" alt="접속 중인 폴드8에 맥 데스크톱 전체가 떠 있는 모습"></a>
</p>

그 과정을 46초로 담았습니다. 접속하면 맥 화면이 꺼지고 데스크톱 전체가 폰으로 넘어오고, 끊으면 다시 돌아옵니다. 그림을 누르면 MP4(7.4 MB)를 내려받을 수 있습니다. 소리는 없습니다.

## 전부 자동으로 됩니다

제가 써본 도구들은 가상 화면을 만들어주기는 했지만, 그 화면으로 바꾸고, 맥 화면을 끄고, 끝나면 원래대로 되돌리는 일은 직접 해야 했습니다. 이 애드온은 접속하고 끊기만 하면 됩니다.

1. 접속하면 폰에 맞춘 화면으로 바뀝니다. 폰 화면 비율과 읽기 좋은 글씨 크기에 맞춘 가상 화면이 맥의 유일한 화면이 됩니다. 메뉴 막대 앱도, 맥에서 누를 버튼도 없습니다.
2. 접속을 끊으면 원래대로 돌아옵니다. 앱에서 종료하거나, 연결이 60초 넘게 끊기거나, Sunshine이 멈춰도 맥 화면이 원래 배치로 돌아오고 창도 그 위로 돌아옵니다.
3. 그다음 맥을 잠그고 화면을 끕니다. 집에 있는 맥이 잠기지 않은 채 화면이 켜져 있지 않고, 아무도 보지 않는 화면에 전기를 쓰지도 않습니다. 맥은 깨어 있는 상태로 네트워크에 연결되어 있어서 밖에서 다시 접속할 수 있습니다.

접속해 있는 동안에도 맥 화면은 꺼져 있어서, 집에서 맥 근처에 있는 사람이 폰으로 하는 작업을 볼 수 없습니다.

맥용 Sunshine에 붙여 쓰는 작은 애드온입니다. 헬퍼 프로그램 하나와 셸 스크립트 몇 개로 되어 있고, Sunshine 자체는 고치지 않습니다.

## 만든 이유

제 환경은 집에 있는 맥북 프로 14인치(M3 Pro)와 외부 모니터, 그리고 갤럭시 Z 폴드8입니다. 밖에서 폴드를 펼쳐 맥으로 작업합니다. 주로 프리미어 프로로 영상 편집을 하고, 다른 앱도 씁니다. 연결은 맥의 Sunshine, 폰의 Artemis, 그 사이의 Tailscale로 합니다.

맥 화면을 그대로 띄우는 방식은 불편했습니다.

- 맥 화면은 16:9, 16:10이고 폴드 안쪽 화면은 4:3에 가깝습니다. 위아래에 검은 띠가 생기고 글씨가 너무 작았습니다.
- 집에 있는 맥 화면이 계속 켜져 있어서, 제가 하는 작업이 그대로 보였습니다.
- 접속을 끝내도 창은 폰에서 쓰던 자리에 남아 있었고, 맥은 잠기지 않은 상태였습니다.

먼저 있는 도구들을 써봤습니다. Sunshine도 맥용 가상 화면 기능을 만드는 중입니다([이슈 #6247](https://github.com/SunshineStream/Sunshine/issues/6247)). 하지만 이 글을 쓰는 시점에는 맥 본체 화면 끄기, 폰에 맞춘 Retina 크기, 종료 후 잠금은 계획에 없었습니다. 다른 가상 화면 앱들은 맥의 마지막 실제 화면을 끌 수 없거나 소스가 공개되어 있지 않았습니다. 그래서 제가 쓰려고 만들었고, 비슷한 환경인 분들이 쓸 수 있게 공개합니다.

## 동작 방식

![세션 흐름](docs/flow.png)

| 언제 | 무슨 일이 일어나나 |
|---|---|
| Artemis에서 "Virtual Display"를 실행 | 폰 해상도에 맞춘 가상 화면이 유일한 화면이 됩니다. 맥 화면은 꺼지고 앱들은 가상 화면으로 옮겨집니다. |
| 사용 중 | 글씨는 손에 든 폰에서 읽기 좋은 크기로 맞춰집니다([글씨 크기](#글씨-크기) 참고). 시스템 설정에서 다른 크기를 고르면 다음 접속 때도 그 크기를 씁니다. |
| 연결이 끊김 | 60초 동안 기다립니다. 그 안에 다시 접속하면 창이 그대로 있습니다. |
| 종료하거나, 60초가 지나거나, Sunshine이 멈춤 | 맥 화면이 원래 배치로 돌아오고, 맥이 잠기고, 화면이 꺼집니다. |

## 테스트한 환경

제가 테스트한 환경은 아래 하나뿐입니다. 다른 기기에서 써보셨다면 [Issues](../../issues)에 결과를 공유해주세요.

| | |
|---|---|
| 맥 | 맥북 프로 14인치 (M3 Pro, 18GB), macOS 26.6.2, 1920×1080 외부 모니터 |
| Sunshine | 2026.1210.14002 (pre-release) |
| 폰 | 갤럭시 Z 폴드8 (SM-F971N), 안쪽 화면 2448×1848 |
| 클라이언트 앱 | Artemis |
| 스트림 | HEVC, 2448×1848, 60fps |
| 네트워크 | 밖에서는 Tailscale 1.104.7, 집에서는 Wi-Fi |
| 결과 | 폴드 안쪽 화면에 1224×924, Retina 글씨 |

필요한 것:

- Apple 실리콘 맥. 인텔 맥은 테스트하지 않았습니다.
- macOS 14 이상. 테스트는 macOS 26에서만 했습니다.
- 2026.914보다 새로운 Sunshine. 이 글을 쓰는 시점의 정식 버전인 2026.914에서는 가상 화면에 변화가 없으면 폰으로 화면이 전송되지 않았습니다(무언가 움직일 때까지 검은 화면). 2026.1210 pre-release에서는 정상입니다.
- 헬퍼를 빌드할 Xcode 명령줄 도구 (`xcode-select --install`).
- Artemis나 Moonlight가 설치된 안드로이드 폰 또는 태블릿. 다른 Moonlight 계열 앱도 같은 방식으로 동작할 것으로 보지만, 저는 Artemis만 써봤습니다.

## 설치 방법

### 1. 맥에 Sunshine 설치

1. [릴리스 페이지](https://github.com/SunshineStream/Sunshine/releases)에서 Sunshine을 받습니다. 정식 버전에 수정이 들어가기 전까지는 2026.914보다 새로운 pre-release를 받으세요.
2. 설치하고 실행합니다. 안내되는 웹 페이지(https://localhost:47990)를 열어 사용자 이름과 비밀번호를 만듭니다.
3. macOS가 Sunshine에 화면 기록과 손쉬운 사용 권한을 요청합니다. 둘 다 허용하세요. 손쉬운 사용 권한이 없으면 폰에서 마우스와 키보드를 조작할 수 없습니다.
4. 맥은 전원에 연결해두세요. 배터리 상태에서는 화면이 꺼지고 1분 뒤 맥이 잠자기에 들어가고, 잠자는 맥에는 접속할 수 없습니다. 맥북이라면 시스템 설정 › 배터리 › 옵션에서 "디스플레이가 꺼져 있을 때 전원 어댑터 사용 시 자동으로 잠자기 방지"도 켜두세요.

### 2. 네트워크 (밖에서 쓸 때만)

집에서는 같은 Wi-Fi에 있으면 폰이 맥을 찾습니다. 밖에서 쓰려면 맥과 폰에 [Tailscale](https://tailscale.com/download)을 설치하고 같은 계정으로 로그인하세요. 맥에서는 "로그인 시 실행"을 켜두면 재시동 후에도 바로 쓸 수 있습니다.

### 3. 폰 앱

1. Artemis([GitHub 릴리스](https://github.com/ClassicOldSong/moonlight-android/releases)) 또는 Moonlight(구글 플레이)를 설치합니다.
2. 맥을 추가합니다. 같은 Wi-Fi에서는 자동으로 보이고, 밖에서는 Tailscale IP 주소(100.x.x.x)로 추가합니다.
3. 앱에 PIN이 나옵니다. Sunshine 웹 페이지의 PIN 메뉴에 입력합니다.
4. 앱 설정에서 해상도를 폰 화면의 원래 해상도로 맞춥니다. 헬퍼는 앱이 요청한 해상도로 가상 화면을 만듭니다. 폴드는 펼친 상태로 접속하세요.

### 4. 이 애드온

```sh
git clone https://github.com/leeyunseokarchive/sunshine-mac-virtual-display-for-android.git
cd sunshine-mac-virtual-display-for-android
./install.sh
```

`install.sh`는 맥과 Sunshine 버전을 확인하고, 헬퍼를 빌드하고, 스크립트를 `~/.config/sunshine/virtual-display`에 복사한 뒤, Sunshine에 "Virtual Display" 앱을 추가합니다. Sunshine의 `apps.json`은 같은 폴더에 백업해둡니다. 설치 중에 세 가지를 묻습니다.

- Scroll Reverser가 설치되어 있으면: 접속 중에는 끌까요? 켜져 있으면 폰의 터치 스크롤 방향도 뒤집힙니다.
- 접속이 끝나면 맥을 잠글까요?
- 새 앱이 보이도록 지금 Sunshine을 다시 시작할까요?

### 5. 접속

Artemis에서 맥을 누르고 "Virtual Display"를 실행합니다. 맥 화면을 그대로 띄우고 싶을 때는 Sunshine 기본 앱인 "Desktop"을 쓰면 됩니다.

## 글씨 크기

Sunshine은 폰의 해상도만 알려주고 실제 화면 크기(인치)는 알려주지 않습니다. 그래서 헬퍼는 화면 비율로 기기 종류를 추정하고, 맥북을 보통 거리에서 볼 때와 비슷한 글씨 크기가 되는 배율을 고릅니다.

| 화면 비율 | 보통 | 배율 | 예시 |
|---|---|---|---|
| 정사각형에 가까움, 1.45:1 미만 | 펼친 폴드 | 2배 | 폴드8 2448×1848 → 1224×924 |
| 길쭉함, 1.85:1 이상 | 일반 폰, 플립 | 2배 | 2400×1080 → 1422×640 |
| 그 사이 | 태블릿 | 1.6배 | 2560×1600 → 1600×1000 |
| 가로가 2000 미만이거나 3200 초과 | TV, 모니터 | 1배 | 1920×1080 → 1920×1080 |

맥의 메뉴와 대화상자가 잘리지 않도록 짧은 쪽은 최소 640포인트를 유지합니다. 그래서 가로로 쓰는 일반 폰은 2배보다 조금 작게 나옵니다.

크기가 맞지 않으면 접속한 상태에서 시스템 설정 › 디스플레이를 여세요. 기본 크기, 글씨를 키운 크기, 공간을 넓힌 크기가 보입니다(폴드8 기준 1224×924, 980×740, 1530×1156). 고른 크기는 같은 기기가 같은 해상도로 다시 접속할 때 그대로 쓰입니다.

## 설정

`~/.config/sunshine/virtual-display/settings.conf`에 있고, 다음 접속부터 적용됩니다.

| 설정 | 기본값 | |
|---|---|---|
| `GRACE` | `60` | 연결이 끊긴 뒤 재접속을 기다리는 시간(초) |
| `END_ACTION` | `lock` | 접속이 끝난 뒤: `lock`(잠그고 화면 끄기), `sleep`(잠자기), `none`(아무것도 안 함) |
| `SCROLL_REVERSER` | `off` | `on`이면 접속 중에 Scroll Reverser를 끄고, 끝나면 다시 켭니다 |

## 문제 해결

로그는 `~/.config/sunshine/virtual-display/smvd.log`에 있습니다. Sunshine 로그는 `~/.config/sunshine/sunshine.log`입니다.

- **무언가 움직일 때까지 폰 화면이 검은색이에요.** Sunshine 2026.914 이하 버전입니다. 더 새로운 pre-release를 설치하세요.
- **앱 목록에 "Virtual Display"가 없어요.** Sunshine을 다시 시작하고 Artemis에서 앱 목록을 새로고침하세요.
- **맥 화면이 다시 켜지지 않았어요.** `~/.config/sunshine/virtual-display/smvd-display restore`를 실행하세요. 종료할 때, 연결이 끊겼을 때, Sunshine이 멈췄을 때 모두 스크립트가 화면을 되돌리고, 헬퍼는 화면을 끄기 전에 배치를 저장해두기 때문에 보통은 일어나지 않습니다.
- **시간이 지나면 맥에 접속이 안 돼요.** 맥이 잠자기에 들어간 것입니다. 설치 방법 1-4를 확인하세요.
- **폰에서 스크롤 방향이 반대예요.** `SCROLL_REVERSER=on`으로 바꾸세요.

## 한계

- 공개되지 않은 macOS API(`CGVirtualDisplay`, `CGSConfigureDisplayEnabled`, `SACLockScreenImmediate`)를 씁니다. macOS 업데이트로 동작하지 않게 될 수 있습니다.
- 맥 1대, 폰 1대에서만 테스트했습니다.
- 크기는 접속할 때 정해집니다. 접속 중에 폴드를 접거나 펼쳤다면 다시 접속하세요.
- 폴드 커버 화면(1972×1248)은 헬퍼가 작은 모니터로 보기 때문에 원래 해상도가 그대로 쓰이고 글씨가 작습니다.
- 아직 테스트하지 못한 것: 맥이 잠긴 뒤 폰에서 잠금을 푸는 것. 폰에 잠금 화면이 보이지 않으면 `END_ACTION=none`으로 바꾸세요.
- 게임 컨트롤러는 다루지 않습니다.

## 삭제

```sh
./uninstall.sh
```

진행 중인 접속을 끝내고, Sunshine에서 "Virtual Display"를 지우고(`apps.json`은 백업), `~/.config/sunshine/virtual-display`를 삭제합니다. 그 밖에 설치되는 것은 없고, 접속하지 않을 때는 아무것도 실행되지 않습니다.

## 다른 방법

- Sunshine 자체의 가상 화면 기능([#6247](https://github.com/SunshineStream/Sunshine/issues/6247)). 필요한 기능이 들어오면 이 애드온 대신 그것을 쓰세요.
- [MacVirtualDisplay](https://github.com/Joowonoil/MacVirtualDisplay): 폰 프로필이 있는 메뉴 막대 앱입니다. 소스는 공개되어 있지 않습니다.

## 이 저장소에 대해

적극적으로 관리할 계획은 없습니다. 비슷한 환경인 분들이 서로 정보를 나눌 수 있도록 이슈는 열어둡니다.

- [기기 사용 결과 공유](../../issues/new?template=device-report.yml): 내 맥과 폰에서 된 것, 안 된 것
- [내 환경 설명](../../issues/new?template=my-setup.yml): 써보고 싶은데 내 환경에 맞는지 잘 모를 때

필요한 부분은 포크해서 자유롭게 고쳐 쓰세요.

## 출처

- 가상 화면 코드는 Andrew Coulson의 [vdisplay](https://github.com/andrewcoul/vdisplay)(MIT)를 바탕으로 했습니다. [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)를 참고하세요.
- AI 코딩 도구(Claude)의 도움을 받아 만들었고, 제 맥과 폰에서 직접 테스트했습니다.

MIT 라이선스
