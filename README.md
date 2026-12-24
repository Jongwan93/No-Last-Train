<p align="center">
  <img src="docs/images/banner.jpg" alt="막차 끊김 - No Last Train" width="100%">
</p>

<h3 align="center">방송이 끊긴 지 열하루. 돌아갈 차는 없어요.</h3>

<p align="center">
  무너진 도시에서 뒤지고, 숨고, 짓고, 장사하며 살아남는 아이소메트릭 좀비 생존 게임<br>
  <sub>An isometric zombie survival game set in a city where the last train has already left.</sub>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.8-478cbf?style=flat-square&logo=godotengine&logoColor=white" alt="Godot 4.8">
  <img src="https://img.shields.io/badge/GDScript-355570?style=flat-square" alt="GDScript">
  <img src="https://img.shields.io/badge/운행_상태-개발_중-c43a2c?style=flat-square" alt="개발 중">
</p>

<p align="center">
  <a href="#-노선-안내">노선 안내</a> ·
  <a href="#-생존-수칙">생존 수칙</a> ·
  <a href="#-승차-방법">승차 방법</a> ·
  <a href="#-조작">조작</a> ·
  <a href="#-앞으로의-운행-계획">운행 계획</a>
</p>

---

> *"문밖은 아직 조용해요."*
>
> 작은 마을의 문 닫힌 집에서 눈을 떠요. 화면에는 체력 막대도, 시계도, 할 일 목록도 없어요.
> 시간을 알고 싶으면 시계를 찾아서 차고, 몸이 어떤지 알고 싶으면 살펴봐야 해요.

## 🚇 노선 안내

### 1호선 · 도시

<table>
  <tr>
    <td width="50%"><img src="docs/images/metro.jpg" alt="고층 빌딩이 늘어선 대도시"></td>
    <td width="50%"><img src="docs/images/street.jpg" alt="간판이 빼곡한 상가 거리"></td>
  </tr>
  <tr>
    <td align="center"><sub>빌딩 숲으로 빽빽한 대도시</sub></td>
    <td align="center"><sub>층마다 간판이 다른 상가 거리</sub></td>
  </tr>
</table>

가장 큰 도시 한 곳과 대도시 8곳, 중소도시 12곳, 마을 30곳이 도로로 이어져 있어요. 새로 시작할 때마다 지도가 달라져요. 아파트 단지, 주택가, 공장 지대, 항구, 공항, 군부대가 있고, 그 사이에는 강과 숲과 바다가 있어요.

### 2호선 · 건물 안

<table>
  <tr>
    <td width="50%"><img src="docs/images/karaoke.jpg" alt="네온 조명이 켜진 노래방"></td>
    <td width="50%"><img src="docs/images/pcbang.jpg" alt="컴퓨터가 늘어선 피씨방"></td>
  </tr>
  <tr>
    <td align="center"><sub>노래방</sub></td>
    <td align="center"><sub>피씨방</sub></td>
  </tr>
</table>

건물 종류가 40가지이고, 저마다 방과 가구와 나오는 물건이 달라요. 계단은 걸어서 오르고, 상가와 병원에는 승강기가 있어요. 좀비도 계단을 알아요.

### 3호선 · 밤

<img src="docs/images/night.jpg" alt="손전등을 비추는 밤의 주택가" width="100%">

낮에 낸 소리는 사라지지 않고 쌓여요. **시끄럽게 산 만큼 밤에 몰려와요.** 등 뒤와 벽 너머는 보이지 않고, 손전등이 비추는 곳만 믿을 수 있어요.

### 4호선 · 거점과 장사

<img src="docs/images/base.jpg" alt="불을 밝힌 작업대와 가판대, 태양광판" width="100%">

출입구를 모두 막으면 그곳이 내 집이에요. 작업대, 텃밭, 발전기를 놓고, 주민을 들이고, 가판대를 열어 손님을 받아요. 가게가 잘되면 약탈자도 소문을 들어요. 내가 죽어도 거점은 남고, 주민 한 명이 뒤를 이어요.

### 5호선 · 무기

<img src="docs/images/guns.jpg" alt="총 옆모습 목록의 일부" width="100%">

권총부터 저격총, 로켓 발사기까지 총 73가지와 부착물 14가지가 있어요. 총마다 반동, 연사, 사거리, 무게, 탄약이 달라요. 근접 무기는 앞에 있는 적을 한꺼번에 베어요.

### 6호선 · 탈것

<table>
  <tr>
    <td width="50%"><img src="docs/images/ride.jpg" alt="오토바이를 타고 달리는 거리"></td>
    <td width="50%"><img src="docs/images/tank.jpg" alt="경찰차 옆에 선 탱크"></td>
  </tr>
  <tr>
    <td align="center"><sub>오토바이</sub></td>
    <td align="center"><sub>탱크도 몰 수 있어요. 교본부터 찾으세요</sub></td>
  </tr>
</table>

자전거, 승용차, 버스, 소방차, 보트, 헬기까지 26가지를 몰 수 있어요. 연료를 넣고, 부품으로 고치고, 짐칸에 살림을 실어요.

## 🩸 생존 수칙

1. **뛰지 마세요.** 뛰는 소리는 멀리 가요.
2. **문을 닫으세요.** 닫힌 문 하나가 하룻밤을 벌어 줘요.
3. **짐은 가볍게.** 무거우면 금방 지치고, 떨어질 때 더 크게 다쳐요.
4. **옥상 끝을 조심하세요.** 난간이 없어요. 건너편으로 가려면 널빤지를 놓으세요.
5. **끊어 쏘세요.** 방아쇠를 당기고 있으면 총구가 하늘로 가요.
6. **누구였는지 잊지 마세요.** 경찰, 간호사, 목수, 요리사, 빈집털이까지, 스무 가지 직업은 시작하는 방법이 모두 달라요.

## 🎫 승차 방법

아직 설치 파일은 없어서 Godot으로 직접 실행해요.

1. [Godot 4.8](https://godotengine.org/download) (표준판)을 받아요.
2. 이 저장소를 받아요. 그림이 커서 조금 걸려요.
   ```bash
   git clone https://github.com/Jongwan93/No-Last-Train.git
   ```
3. Godot에서 **가져오기**를 눌러 `project.godot`을 열고 **F5**를 눌러요. 처음 열 때는 그림을 준비하느라 잠시 기다려야 해요.

지금은 Windows에서만 확인했어요.

## 🎮 조작

| 키 | 하는 일 |
|---|---|
| `W` `A` `S` `D` / `Shift` | 걷기 / 달리기 |
| `Space` | 울타리나 세워 둔 차 넘기 |
| 마우스 오른쪽 누르기 → 왼쪽 클릭 | 조준 → 공격 |
| `R` / `Z` | 재장전 / 무기 바꾸기 |
| `F` 누르고 있기 | 상자와 가구 뒤지기 |
| `E` | 문, 탈것, 상인, 작업대 쓰기 |
| `I` / `H` | 소지품 / 몸 상태 |
| `B` | 짓기 |
| `J` / `M` / `N` | 수첩 / 주변 지도 / 전체 지도 |
| `Esc` | 창 닫기, 잠깐 멈춤 |

나머지는 게임 첫 화면의 **조작 안내**나 `F1`에 있어요. 창을 열어도 게임은 멈추지 않으니, 가방은 안전한 곳에서 여세요.

## 🚧 앞으로의 운행 계획

- [x] 드넓은 도시와 건물 안
- [x] 거점, 장사, 주민, 약탈자
- [x] 탈것, 총과 부착물
- [x] 첫 화면과 도입부
- [ ] 여럿이 함께하는 멀티플레이
- [ ] 설치 없이 실행하는 배포판

<details>
<summary><b>기관실 (개발하는 분께)</b></summary>

<br>

- 코드는 `scripts/`에 있고, 파일마다 하는 일은 [설계 문서](docs/DESIGN.md)에 적혀 있어요.
- 새 총은 `scripts/arsenal.gd`, 새 건물은 `scripts/buildings.gd`, 새 직업은 `scripts/jobs.gd`의 표에 줄을 더하면 돼요.
- 그림은 `tools/art/`의 스크립트로 굽고, 소리는 파일 없이 코드로 만들어요.
- 자동 시험은 Git Bash에서 돌려요. `GODOT`에는 내 컴퓨터의 Godot 실행 파일 위치를 넣어요.
  ```bash
  GODOT=/path/to/godot bash tests/run.sh
  ```

</details>

---

<p align="center"><sub>이번 열차는 마지막 열차였습니다. 안전한 밤 되세요.</sub></p>
