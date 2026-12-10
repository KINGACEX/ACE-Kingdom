# Engine Decision Record

**Status:** PROVISIONAL — Godot 4.7.2 stable selected for the first production slice.  
**Review trigger:** first Android performance benchmark, networking spike, and asset-pipeline test.

## Decision context

ACE RUSHVERSE is Android-first, multiplayer, stylized 3D, and being developed under a strict free/open-source-first constraint. The repository began as an empty project apart from its MIT license. There is no existing Unity or Godot project to preserve.

## Unity

**Strengths**
- Mature 3D production ecosystem and broad third-party asset/tool market.
- Strong mobile deployment pipeline and large pool of tutorials and developers.
- Official multiplayer stack includes Netcode for GameObjects for smaller GameObject-based sessions and Netcode for Entities for server-authoritative, high-performance ECS workloads.
- Potentially faster access to ready-made production workflows for a visually ambitious 3D game.

**Costs and risks**
- Unity is proprietary software; plan eligibility and terms must be tracked.
- Unity Personal's current published financial threshold is USD $200,000 over the most recent 12-month period. Check the current terms before a commercial release or material funding change.
- A large asset ecosystem does not mean assets are free or licensed for this project.
- Multiplayer services and hosting must be evaluated separately; engine networking does not remove server and operations costs.

## Godot

**Strengths**
- MIT-licensed, open-source engine with no engine royalty.
- Lightweight editor and project format; strong fit for a cost-controlled Android-first prototype.
- Built-in high-level multiplayer APIs and ENet peer support make a small-session prototype possible without purchasing a networking package.
- GDScript enables rapid iteration; C# is available through the .NET editor build.

**Costs and risks**
- Smaller commercial asset and plugin ecosystem than Unity.
- More custom engineering may be needed for production-scale online services, advanced vehicle systems, content pipelines, and large-scale creator tooling.
- Godot's built-in networking is a foundation, not a complete hosted multiplayer platform.
- The selected baseline is the stable 4.7.2 release; do not move production builds to release candidates.

## Decision

Use **Godot 4.7.2 stable** as the initial engine for the first playable slice.

Reasoning:
1. It aligns with the approved free/open-source-first constraint.
2. It avoids introducing a proprietary engine dependency before a working prototype exists.
3. It supports Android export and the intended 8–12-player networking experiment.
4. It allows the team to prove the core loop before taking on more tooling and licensing complexity.

This is not a claim that Godot is universally better than Unity. Unity may be the better choice if the benchmark demonstrates a material advantage in mobile rendering, vehicle/animation tooling, multiplayer reliability, or production throughput that justifies its licensing and workflow costs.

## Why not use both engines in parallel?

A single shipped game should have one authoritative runtime. Maintaining two full implementations would double gameplay, UI, networking, content, build, and QA work. That is not an efficient route for this project.

The evaluation may include a small isolated Unity comparison spike, but no second full game implementation will be maintained. Any engine switch must be supported by benchmark evidence and a deliberate migration decision.

## Benchmark gate

Before locking the engine for the whole MVP, compare representative slices on equivalent target hardware:

- Android package size and cold-start time.
- Stable frame pacing on a lower-end Android device.
- Character controller and camera responsiveness.
- Simple stylized 3D scene rendering and memory use.
- 8–12-player test session architecture and replication behavior.
- Build/export reliability and CI feasibility.
- Total free-tooling requirements and licensing obligations.

No paid asset, subscription, or hosted multiplayer service is required for this benchmark.

## Official references

- Godot MIT license: https://godotengine.org/license/
- Godot high-level multiplayer documentation: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
- Unity Personal eligibility: https://unity.com/products/unity-personal
- Unity Editor software terms: https://unity.com/legal/editor-terms-of-service/software

Licensing and eligibility must be rechecked at the point of commercial release.
