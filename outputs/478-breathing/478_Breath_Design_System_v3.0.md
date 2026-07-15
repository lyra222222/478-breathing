# 478 Breath Design System v3.0

> Single source of truth for the current 478 breathing companion UI.

Reference source: `Design UI Based on Requirements.zip`, originally from `https://www.figma.com/design/GaBnJcjJdhUAsDn9arcxZ4/Design-UI-Based-on-Requirements`.

## 0. Core Principle

`478 呼吸法` is not a timer app. It is a calm deep-ocean breathing companion represented by a living jellyfish.

The interface should feel quiet, dark, immersive, and soft. If a visual choice makes the user feel rushed, monitored, or judged, reject it.

## 1. Visual Theme

Theme name: **Deep Ocean Lavender Companion**

The UI is based on:

- Dark ocean background
- Lavender glow
- Soft jellyfish companion
- Rising bubbles
- Minimal glass cards
- Serif title typography
- Calm, slow transitions

Avoid:

- Bright app-dashboard surfaces
- Heavy white cards
- Hard outlines
- Loud gradients
- Competitive progress language
- Account/payment/productivity patterns

## 2. Color System

```text
Ocean top:        #060a1e
Ocean middle:     #090e28
Ocean bottom:     #06111f
Primary lavender: #c8b0ff
Text primary:     #e8e3f5
Inhale blue:      #7ecef0
Exhale seafoam:   #72ddb4
Card surface:     rgba(255,255,255,0.045)
Selected card:    rgba(200,176,255,0.12)
Subtle border:    rgba(200,176,255,0.12)
Strong border:    rgba(200,176,255,0.38)
Modal surface:    rgba(14,17,53,0.97)
```

Usage:

- Background should stay dark and immersive.
- Lavender is the primary action and selected state color.
- Blue is reserved for inhale.
- Lavender is reserved for hold and main emphasis.
- Seafoam is reserved for exhale.
- White text must be softened with opacity unless it is the main title or active control.

## 3. Typography

```text
All UI text: PingFang SC / Hiragino Sans GB / Microsoft YaHei / system-ui
```

Rules:

- The entire product uses PingFang SC first, including home title, training timer, controls, modal copy, and captions.
- Do not introduce serif display fonts unless the product direction is explicitly changed.
- Controls use compact sans-serif sizing for readability.
- Avoid heavy display weights.
- Keep letter spacing natural except for small breathing labels and captions.

## 4. Page Templates

### Home

```text
Small floating jellyfish
478 呼吸法
吸气 · 屏息 · 呼气
2x2 translucent mode grid
Safety note
```

Mode cards:

- Dark translucent surface
- 22px rounded corners
- Lavender border on selected card
- Icon block at top
- Icons must use the Figma AI zip inline SVG set: wave, ripple, night moon, and breathing waveform.
- Do not recreate mode icons with CSS pseudo-elements or numeric text.
- Icon containers use a soft lavender glass fill with no visible default stroke; hover, active, and selected states only raise color/fill intensity without changing icon size or adding border weight.
- Mode title and short context

### Training

```text
Top row: 返回 / mode name / sound
Phase label
Guidance copy
Interactive jellyfish
Countdown ring
Round + segmented progress
Primary action
Secondary stop action
Safety note
```

The jellyfish remains the emotional center. The countdown and controls sit below it and must never overlap it.

### Completion Modal

```text
Blurred dark overlay
Dark rounded modal
Completion copy
Feedback chips
Primary recommendation button
Secondary home button
```

Do not allow accidental backdrop or Escape dismissal behavior unless explicitly requested.

## 5. Jellyfish System

The page jellyfish follows the dynamic `JellyfishSVG` / `AnimatedTentacles` structure from the Figma AI zip `src/app/App.tsx`.

The standalone `assets/jellyfish.svg` file is treated as a static reference asset only. The live home and training screens use inline SVG so they can preserve the Figma-only behavior: short tentacles, bell clipping mask, lowered face, mouth state, and path-morphed tentacle wave.

Do not:

- Replace the jellyfish asset with unrelated imagery.
- Change the bell/body SVG path geometry.
- Break the existing mouth open/closed state.
- Override timer-driven breathing scale with a separate unsynchronized animation.

Allowed:

- Recolor through CSS fills/strokes.
- Adjust glow, opacity, shadow, and scale variables.
- Keep Figma keyframes available for reference, but training scale must stay synchronized with the existing timer-driven state.
- Animate tentacle paths through the Figma Catmull-Rom/rAF wave algorithm.
- Use `clipPath` to hide tentacles inside the bell and `scaleX(0.8) scaleY(0.8)` on the tentacle group.

Breathing states:

```text
Ready:  closed mouth, soft lavender glow, idle scale 1.00 -> 1.14
Inhale: open mouth, blue phase color, scale 1.00 -> 1.28
Hold:   closed mouth, lavender phase color, held scale 1.28 with slight drift
Exhale: open mouth, seafoam phase color, scale 1.28 -> 1.00
```

## 6. Motion System

```text
Page transition feel: soft fade / vertical drift
Home jellyfish: gentle float
Background bubbles: slow upward drift
Button press: scale 0.98
Progress: smooth linear fill
```

Keyframes available in the implementation:

- `jellyIdle`
- `jellyBreatheIn`
- `jellyHold`
- `jellyBreatheOut`
- `jellyFloat`
- `bubbleRise`

Rules:

- No bounce, shake, flash, or elastic effects.
- Respect `prefers-reduced-motion`.
- Motion should feel underwater and slow.

## 6.1 Breath Audio

The breathing cue audio is generated locally in the browser.

- Use `SpeechSynthesis` for spoken `吸气` / `屏息` / `呼气` cues.
- Use Web Audio generated noise for soft inhale and exhale airflow.
- Use a short, quiet synthesized sine cue for hold; do not use airflow noise during hold.
- Do not bundle third-party audio files by default.
- If external recorded assets are added later, only use clearly licensed CC0 or Pixabay License-compatible files and record the source URL plus license in this document.

Segmented progress uses the same phase colors as the countdown ring:

- Each segment stores its phase with `data-phase="inhale|hold|exhale"`.
- Inhale segments use the inhale ring color, hold segments use the hold ring color, and exhale segments use the exhale ring color.
- Completed segments keep their original phase color; the active segment color matches the current countdown ring.

## 7. One-Screen Mobile Fit

The home and practice screens should fit inside one portrait viewport on common phones whenever possible.

Target viewport matrix:

```text
Compact:  360x740, 375x667
Standard: 375x812, 390x844, 393x852
Large:    414x896, 430x932, 412x915
iPhone 17 Pro baseline: about 402x874 CSS px
```

Rules:

- Use `svh` and `clamp()` for vertical sizing.
- Compress decoration before hiding functional content.
- Keep home title, mode cards, and safety note visible together.
- Keep practice navigation, phase cue, jellyfish, countdown, progress, actions, and safety note visible together.
- Body and helper copy should target at least `13px` on the iPhone 17 Pro baseline; compact-height fallbacks may go down to `11.5px` only for safety notes.
- Important practice states should stay at `20px-22px`; mode titles should stay around `20px-24px`.
- The segmented progress bar is `6px` high by default and keeps phase-specific colors.
- The practice jellyfish preview size is `1.25x` the prior base size: default `clamp(148px, 40vw, 190px)`, with smaller compact-height fallbacks.
- The practice jellyfish may shift down by about half its base height, but the shift must reduce on compact-height devices so it never covers text.
- The practice jellyfish container should not clip tentacle ends; outer layout can use `overflow: visible`, while the SVG bell/tentacle `clipPath` remains intact for the Figma mask.
- On heights below `740px`, reduce mascot, cards, countdown, padding, and button height.
- On heights below `690px`, hide secondary decorative text if needed, but do not hide mode names or primary actions.
- Horizontal overflow is never acceptable.

Priority order:

```text
Core actions > phase state > mode names > safety note > mascot size > decorative details
```

## 8. Functional Boundaries

The UI may change, but these behaviors must not change:

- Four breathing modes
- Inhale / hold / exhale durations
- Cycle counts
- Start / pause / continue / stop / return behavior
- Sound toggle behavior
- Page-hidden auto-pause behavior
- Completion feedback and recommendation rules
- Existing safety copy unless requested

Web prototype boundary:

- Login
- Payment
- Subscription
- Account system
- Long-term history
- Medical diagnosis

Native App commerce is tracked separately in:

```text
478_Native_App_Backend_Commercialization_Plan.md
```

The native App Store product may add StoreKit 2 purchases and remote character assets. The recommended v1 commercial path is no custom login: StoreKit restores purchases through the user's Apple ID, while Supabase only hosts the remote character catalog and asset manifests so new characters can be added without an app binary release. Supabase-backed entitlements, transaction verification, account flows, and synced history are later layers. Those commercial patterns should not be added to the current single-file Web prototype unless explicitly requested.
