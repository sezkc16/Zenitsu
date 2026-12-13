# Zenitsu — apna mod menu dylib (skeleton)

Ye ek starting template hai: ImGui + Metal overlay menu, Dobby hooks,
pattern scanner, aur GitHub Actions automatic build.

## Build kaise hoga (koi Mac nahi chahiye)

1. Is folder ko zip karo (`.github`, `src`, `scripts`, `.gitmodules`, `README.md`).
2. GitHub pe naya repo banao (public), saari files upload karo.
   - Agar git command line use kar sakte ho to zyada aasan:
     `git init && git add . && git commit -m init && git push`
   - Web upload mein submodules nahi aayenge — isliye pehli baar `git push` strongly recommended hai
     (warna ImGui/Dobby folders GitHub pe khaali dikhenge aur build fail hoga).
   - Agar web upload hi karna hai to ImGui aur Dobby ko zip download karke
     unke andar ki files `imgui/` aur `dobby/` folders mein daal do, phir upload karo.
3. Repo ke **Actions** tab mein jaao → "Build Zenitsu dylib" workflow chalega automatically.
4. Run ke andar **Artifacts → Zenitsu-dylib** se `Zenitsu.dylib` download karo.
5. Us dylib ko apne sideload tool (ESign / TrollStore / SideStore) se game mein inject/sign karo.

## Code kahan hai

- `src/main.mm` — dylib entry (constructor), hooks + overlay start
- `src/Overlay.mm` — full-screen passthrough window + Metal render loop
- `src/Menu.mm` — menu UI (tabs, toggles, sliders) + purple theme
- `src/Scanner.cpp` — runtime pattern scanner (UnityFramework)
- `src/Hooks.mm` — Dobby hooks, anti-debug, anti-cheat bypass stubs
- `src/Offsets.h` — saare patterns/offsets/config **ek hi file mein**
- `scripts/build.sh` — clang se dylib build (Actions isi ko chalata hai)

## Agla kaam (features)

1. Game ke liye sahi pattern dhoondho: Il2CppDumper se `UnityFramework` dump karo,
   IDA mein function dhoondho, pattern banao, `Offsets.h` mein daalo.
2. `Hooks.mm` mein `InstallGameHooks()` ke andar DobbyHook uncomment karke apna hook lagao.
3. ESP/aimbot features apne hisaab se likho — purani binary se sirf ideas lo, code naya likho.
4. Anti-cheat: game jo checks karta hai unhe RE karke ek-ek bypass likho
   (pata, metadata, integrity, ptrace, jailbreak checks).

## Dhyaan do

- Ye sirf seekhne ke liye skeleton hai. Game update pe offsets/patterns badlenge — `Offsets.h` update karna padega.
- Ban risk hamesha rehta hai. Apni marzi se use karo.
