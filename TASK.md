# RACER - Task Tracker

## Current Sprint: 3D Aircraft Redesign

### Active Tasks

| Task | Status | Date Added | Notes |
|------|--------|------------|-------|
| Phase 1 Complete | DONE | 2026-01-15 | Core racing foundation implemented |
| 3D Aircraft Redesign | DONE | 2026-01-15 | Converted to full 3D aircraft racing |
| Phase 2 Planning | PENDING | 2026-01-15 | RPG progression systems |

---

## 3D Aircraft Redesign - COMPLETE
> Completed: 2026-01-15 | Major pivot from 2D car racing to 3D aircraft racing

- [x] Port WebGL rendering system from warchief project
- [x] Create 3D math utilities (Transform3d)
- [x] Implement Camera3D with 3rd person follow modes
  - [x] Third person camera
  - [x] Chase camera
  - [x] Cockpit camera
  - [x] Cinematic camera
- [x] Create aircraft mesh (race car + fighter jet hybrid)
  - [x] Fuselage with nose cone
  - [x] Delta wings
  - [x] Vertical tail stabilizer
  - [x] Engine/afterburner section
  - [x] Cockpit canopy
- [x] Implement 3D flight physics
  - [x] Thrust, drag, lift forces
  - [x] Pitch, yaw, roll rotation
  - [x] Auto-leveling
  - [x] Nitro/afterburner system
  - [x] Minimum altitude enforcement
- [x] Create shader programs
  - [x] Default lit shader with Phong lighting
  - [x] Terrain shader with fog
  - [x] Speed effect shader
- [x] Update game engine for 3D world
- [x] Update input system for aircraft controls
  - [x] W/S for thrust
  - [x] A/D for roll and yaw
  - [x] Q/E for pitch
  - [x] Space for afterburner
  - [x] C for camera toggle
- [x] Create 3D HUD with flight instruments

---

## Implementation Roadmap

### Phase 1: Core Racing Foundation (Foundation) - COMPLETE
> Completed: 2026-01-15 | Dependencies: None

- [x] **1.1** Initialize Flutter Web project
- [x] **1.2** Create rendering pipeline (CustomPainter approach for portability)
  - [x] Pseudo-3D rendering system
  - [x] Camera following player
  - [x] Speed effects (vignette, speed lines)
- [x] **1.3** Implement track rendering
  - [x] Track geometry with perspective
  - [x] Road surface with markings
  - [x] Rumble strips
  - [x] Sky gradient
- [x] **1.4** Build vehicle system
  - [x] Vehicle model rendering
  - [x] Vehicle physics (acceleration, braking, steering)
  - [x] Collision detection
  - [x] Drift mechanics
  - [x] Nitro boost system
- [x] **1.5** Create input system
  - [x] WASD movement controls
  - [x] Arrow key alternatives
  - [x] Nitro trigger (Space/Shift)
  - [x] Pause (ESC)
- [x] **1.6** Implement race loop
  - [x] Race start countdown
  - [x] Lap tracking
  - [x] Position calculation
  - [x] Race completion
  - [x] AI opponents (5 racers)
- [x] **1.7** Basic HUD
  - [x] Speedometer
  - [x] Position indicator
  - [x] Lap counter
  - [x] Nitro gauge
  - [x] Minimap
  - [x] Race timer
  - [x] Best lap display

### Phase 2: RPG Progression (Core Features)
> Estimated complexity: Medium | Dependencies: Phase 1

- [ ] **2.1** Driver progression system
  - [ ] XP tracking and level calculation
  - [ ] Skill points allocation
  - [ ] Driver stats model
- [ ] **2.2** Skill tree implementation
  - [ ] Three branches (Speed, Control, Tactics)
  - [ ] Skill unlock logic
  - [ ] Skill effect application
- [ ] **2.3** Vehicle upgrade system
  - [ ] Component model (engine, brakes, etc.)
  - [ ] Upgrade tiers and effects
  - [ ] Cost and unlock requirements
- [ ] **2.4** Save/Load system
  - [ ] IndexedDB storage
  - [ ] Save game structure
  - [ ] Auto-save functionality
- [ ] **2.5** Configuration system
  - [ ] JSON config loading
  - [ ] Balance value management
  - [ ] Hot-reload for development

### Phase 3: Season & Career (Game Modes)
> Estimated complexity: Medium | Dependencies: Phase 2

- [ ] **3.1** Grand Prix structure
  - [ ] GP calendar (12 events)
  - [ ] Track variety
  - [ ] Points system
- [ ] **3.2** Session types
  - [ ] Practice mode
  - [ ] Qualifying
  - [ ] Race day
- [ ] **3.3** Championship tracking
  - [ ] Standings table
  - [ ] Season progression
  - [ ] End-of-season rewards
- [ ] **3.4** Rival system
  - [ ] Rival AI personalities
  - [ ] Rival challenges
  - [ ] Rival defeat rewards
- [ ] **3.5** AI opponents
  - [ ] Basic racing AI
  - [ ] Difficulty scaling
  - [ ] Ollama integration for adaptive behavior

### Phase 4: Garage & Collection (Meta-Game)
> Estimated complexity: Medium | Dependencies: Phase 2

- [ ] **4.1** Garage UI
  - [ ] 3D vehicle display
  - [ ] Collection grid view
  - [ ] Vehicle stats panel
- [ ] **4.2** Vehicle acquisition
  - [ ] Dealership/store
  - [ ] Blueprint collection
  - [ ] Achievement rewards
- [ ] **4.3** Visual customization
  - [ ] Livery editor
  - [ ] Decal placement
  - [ ] Wheel selection
  - [ ] Color picker
- [ ] **4.4** Garage progression
  - [ ] Garage level system
  - [ ] Slot expansions
  - [ ] Premium features unlock

### Phase 5: Replay & Video (Engagement)
> Estimated complexity: High | Dependencies: Phase 1

- [ ] **5.1** Race data recording
  - [ ] Position sampling
  - [ ] Input capture
  - [ ] Event markers
- [ ] **5.2** Replay playback
  - [ ] State reconstruction
  - [ ] Playback controls
  - [ ] Speed adjustment
- [ ] **5.3** Camera system
  - [ ] Multiple camera modes
  - [ ] Smooth transitions
  - [ ] Free camera controls
- [ ] **5.4** Highlight detection
  - [ ] Overtake detection
  - [ ] Close call detection
  - [ ] Finish line moments
- [ ] **5.5** Clip management
  - [ ] Auto-capture highlights
  - [ ] Manual clip creation
  - [ ] Clip library
- [ ] **5.6** Export/Share
  - [ ] Video export
  - [ ] Replay code sharing
  - [ ] Social integration

### Phase 6: Multiplayer & Social (Community)
> Estimated complexity: Very High | Dependencies: Phases 1, 5

- [ ] **6.1** Network infrastructure
  - [ ] WebSocket server setup
  - [ ] Connection management
  - [ ] State synchronization
- [ ] **6.2** Lobby system
  - [ ] Lobby creation/joining
  - [ ] Ready-up system
  - [ ] Race settings
- [ ] **6.3** Real-time racing
  - [ ] Position interpolation
  - [ ] Collision handling
  - [ ] Lag compensation
- [ ] **6.4** Chat system
  - [ ] Global chat
  - [ ] Lobby chat
  - [ ] Direct messages
  - [ ] Moderation tools
- [ ] **6.5** Friend system
  - [ ] Friend requests
  - [ ] Friend list
  - [ ] Activity feed
- [ ] **6.6** Leaderboards
  - [ ] Global rankings
  - [ ] Track records
  - [ ] Season standings
- [ ] **6.7** Clubs/Teams
  - [ ] Club creation
  - [ ] Club chat
  - [ ] Team events

### Phase 7: Visual Polish (Quality)
> Estimated complexity: Medium | Dependencies: Phase 1

- [ ] **7.1** Speed effects
  - [ ] Motion blur shader
  - [ ] Speed lines
  - [ ] Dynamic FOV
- [ ] **7.2** Particle systems
  - [ ] Tire smoke
  - [ ] Sparks
  - [ ] Exhaust effects
  - [ ] Weather particles
- [ ] **7.3** Environment effects
  - [ ] Dynamic lighting
  - [ ] Trackside blur
  - [ ] Light trails
- [ ] **7.4** Audio system
  - [ ] Engine sounds
  - [ ] Environment audio
  - [ ] Music system
- [ ] **7.5** UI polish
  - [ ] Animations
  - [ ] Transitions
  - [ ] Responsive design

### Phase 8: Mobile Preparation (Platform)
> Estimated complexity: High | Dependencies: All previous phases

- [ ] **8.1** Touch controls
  - [ ] Virtual steering wheel
  - [ ] Touch buttons
  - [ ] Gesture support
- [ ] **8.2** Gyroscope steering
  - [ ] Tilt calibration
  - [ ] Sensitivity settings
  - [ ] Motion controls
- [ ] **8.3** Mobile UI
  - [ ] Responsive layouts
  - [ ] Touch-friendly buttons
  - [ ] Simplified menus
- [ ] **8.4** Performance optimization
  - [ ] Draw call reduction
  - [ ] LOD system
  - [ ] Memory management
- [ ] **8.5** Platform builds
  - [ ] iOS build configuration
  - [ ] Android build configuration
  - [ ] Platform-specific features

---

## Achievement System Tasks

### Achievement Categories Implementation

- [ ] **ACH-1** Achievement framework
  - [ ] Achievement data model
  - [ ] Progress tracking
  - [ ] Unlock logic
  - [ ] Notification system
- [ ] **ACH-2** Racing achievements (20+)
- [ ] **ACH-3** Collection achievements (10+)
- [ ] **ACH-4** Social achievements (10+)
- [ ] **ACH-5** Skill achievements (15+)
- [ ] **ACH-6** Trophy room display
- [ ] **ACH-7** Visual reward system

---

## Discovered During Work

### OS Crash Prevention Guardrails - COMPLETE
> Completed: 2026-01-15 | Critical stability fixes to prevent OS crashes

The project was causing OS crashes due to several unbounded resource issues. The following guardrails were implemented:

- [x] **CRITICAL: Infinite loop in angle normalization** (`transform3d.dart:111-118`)
  - While loops could infinite loop with NaN/Infinity values
  - Fixed: Use modulo arithmetic O(1) instead of while loops
  - Added NaN/Infinity detection with safe fallback to 0

- [x] **HIGH: Unbounded physics accumulator** (`game_engine.dart:156-161`)
  - Physics loop could spiral out of control
  - Fixed: Added max iteration limit (10 per frame)
  - Added accumulator overflow clamping
  - Added error tracking with auto-stop after 60 consecutive errors

- [x] **MEDIUM: Unbounded position/velocity growth** (`vehicle_physics.dart`)
  - Positions could grow to infinity, causing float precision loss
  - Fixed: World bounds clamping (-100000 to 100000)
  - Added velocity validation and reset on invalid values

- [x] **MEDIUM: WebGL buffer memory leak** (`webgl_renderer.dart`)
  - Mesh buffers cached indefinitely, causing VRAM exhaustion
  - Fixed: Added buffer cache limit (100 max)
  - Added automatic cleanup of oldest 25% when limit reached

- [x] **MEDIUM: Unbounded list growth** (`racing_state.dart`)
  - Lap times, checkpoints, AI vehicles lists grew unboundedly
  - Fixed: Added maximum limits (100 lap times, 200 checkpoints, 20 AI)
  - Added validation for NaN/Infinity lap times

- [x] **MEDIUM: Input validation** (`vehicle_physics.dart`)
  - No validation of physics inputs could cause NaN propagation
  - Fixed: Full input validation with safe fallbacks
  - Added parameter clamping to valid ranges

- [x] **LOW: Random instance allocation** (`camera3d.dart`)
  - New Random() created every frame (60/sec) causing GC pressure
  - Fixed: Reuse single Random instance

### Flutter Rebuild Storm Fix - COMPLETE
> Completed: 2026-01-16 | Critical fix for Chrome/Ubuntu system crashes

- [x] **CRITICAL: notifyListeners called every frame** (`game_engine.dart`, `game_engine_3d.dart`)
  - `notifyListeners()` was called 60 times/second
  - This triggered `setState()` in the UI, causing full Flutter widget tree rebuilds
  - Combined with WebGL rendering, this overwhelmed the browser causing system freezes
  - Fixed: Throttled UI updates to 10fps max (100ms interval)
  - HUD displays don't need 60fps updates; 10fps is sufficient

- [x] **HIGH: Object allocation in render loop** (`game_engine_3d.dart`)
  - `Transform3d()` created fresh every frame for ground mesh
  - Fixed: Cache ground transform as class member

- [x] **MEDIUM: Excessive ground mesh complexity** (`game_engine_3d.dart`)
  - 50x50 divisions = 2500 cells with 10,000 vertices
  - Fixed: Reduced to 20x20 divisions = 400 cells (6x reduction)

- [x] **MEDIUM: Frame budget tracking** (`game_engine_3d.dart`)
  - Added frame skip when overloaded (>50ms frame time)
  - Added dropped frame warning after 30 consecutive drops

### Control Inversion Fix - COMPLETE
> Completed: 2026-01-16 | A/D keys were reversed

- [x] **Controls: A/D steering swapped** (`game_engine.dart:238-245`, `game_engine_3d.dart:372-380`)
  - A key now correctly steers left, D key steers right
  - Fixed in both 2D and 3D game engines

---

## Completed Tasks

| Task | Completed Date | Notes |
|------|---------------|-------|
| Initial research on racing games | 2026-01-14 | See PLANNING.md References |
| Create PLANNING.md | 2026-01-14 | Comprehensive design document |
| Create TASK.md | 2026-01-14 | This file |

---

## Notes

### Port Reminder
**Web application runs on port 8118** - Always use this port for development server.

### Key Files
- `PLANNING.md` - Full architecture and design document
- `CLAUDE.md` - Development guidelines and rules
- `RACER-CONTEXT-ENGINEERING-PROMPT.md` - AI assistant context

### Technology Decisions
- **Framework**: Flutter Web (cross-platform)
- **3D Rendering**: Custom WebGL
- **State Management**: Centralized GameState
- **AI**: Ollama for commentary and adaptive AI
- **Package Manager**: Always use `uv` instead of `pip`
