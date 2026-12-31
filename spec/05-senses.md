# 05 · Multimodal & Device Node Bus

## Problem

A coding CLI running in a terminal is disconnected from the physical environment: it cannot hear spoken voice commands, speak aloud, inspect a camera feed or desktop screen, or sense ambient device context.

Integrating hardware drivers directly into the core host daemon creates two engineering failures:

1. **Tight Hardware Coupling**: Microphone, TTS, camera, and mobile sensor APIs differ wildly across macOS, Linux, Windows, iOS, and Android.
2. **Context Flooding from Raw Sensor Streams**: Continuous physical signals fluctuate constantly (ambient noise, minor GPS drift, bounding-box jitter, battery percentage ticks). Forwarding raw sensor updates directly to an LLM floods the event queue and burns context tokens on meaningless noise.

Module 05 connects physical senses and actuators through a uniform **Device Node Bus** supporting both **on-demand pull/act calls** and **significant-change debounced push events**.

---

## Architecture Overview

```mermaid
flowchart LR
    subgraph Nodes["External Device Nodes"]
        VOICE["Audio Node (Wake-Word / STT / TTS)"]
        VIS["Vision Node (Camera / Screen)"]
        SENS["Mobile & Ambient Sensor Nodes"]
    end

    BUS["Node Bus Broker"]
    Q["Unified Event Queue (01)"]
    CLI["Primary Coding CLI Session"]

    Nodes -->|"register manifest & heartbeat"| BUS
    Nodes -->|"local deadband + temporal debounce"| BUS
    BUS -->|"significant state change (priority 10 or 30)"| Q
    CLI -->|"on-demand pull / act"| BUS
    BUS -->|"invoke node capability"| Nodes
```

---

## 1. Unified Node Registration Protocol

Every peripheral or companion device connects to the local Node Bus (via Unix domain socket, authenticated local WebSocket/HTTP, or stdio child process) as an independent **Node**. Upon connection, the node publishes a capability manifest:

```json
{
  "node_id": "desk-mac-av",
  "name": "Desk Workstation Audio & Vision",
  "status": "online",
  "capabilities": [
    {
      "id": "audio.input",
      "modes": ["push"],
      "description": "Local wake-word detection and utterance-segmented STT dictation"
    },
    {
      "id": "audio.output",
      "modes": ["act"],
      "actions": ["speak", "stop"],
      "description": "Local neural TTS playback with instant barge-in interruption"
    },
    {
      "id": "vision.screen",
      "modes": ["pull"],
      "actions": ["capture"],
      "description": "On-demand display or window screenshot capture"
    },
    {
      "id": "vision.camera",
      "modes": ["pull"],
      "actions": ["capture"],
      "description": "On-demand webcam still frame capture"
    }
  ]
}
```

### Standard Capability Domains

| Capability Prefix | Direction | Typical Implementations |
| :--- | :--- | :--- |
| `audio.input` | `push` / `pull` | Local wake-word engine + VAD-segmented Speech-to-Text (Whisper / OS native dictation). |
| `audio.output` | `act` | Text-to-Speech synthesis and speaker playback (`speak`, `stop`). |
| `vision.camera` | `pull` / `push` | Still frame capture or locally gated motion/object transition events. |
| `vision.screen` | `pull` | Active display or specific window screenshot capture on explicit request. |
| `sensor.mobile` | `pull` / `push` | Optional phone companion reporting coarse geofence transitions (`home` / `away` / `transit`) or charging state. |
| `sensor.ambient` | `pull` / `push` | Optional smart-home or room telemetry (presence, temperature, lighting, door state). |

Nodes may disconnect and reconnect at any time without disrupting the Persistent Host (Module 01). Querying `node.list()` returns currently online nodes and their live capabilities.

---

## 2. On-Demand Pull & Act (`node.pull` / `node.act`)

During an active turn, the agent interacts synchronously with connected nodes through two minimal tool primitives:

### `node.pull` (Read Current State or Media)

```json
{
  "node_id": "desk-mac-av",
  "capability": "vision.camera",
  "params": { "max_width": 1280, "format": "jpeg" }
}
```

Response:
```json
{
  "ok": true,
  "node_id": "desk-mac-av",
  "capability": "vision.camera",
  "ts": "2026-05-01T14:22:09Z",
  "media_path": "/tmp/rin-nodes/cam_20260501_142209.jpg",
  "meta": { "width": 1280, "height": 720, "mime_type": "image/jpeg" }
}
```

Binary payloads (images, audio clips, video snippets) are always written to local staging files and referenced by path + compact metadata — never inlined as multi-megabyte Base64 strings inside JSON tool logs.

### `node.act` (Trigger Physical Output)

```json
{
  "node_id": "desk-mac-av",
  "capability": "audio.output",
  "action": "speak",
  "params": {
    "text": "The staging migration finished with zero errors.",
    "voice": "default",
    "interrupt": true
  }
}
```

---

## 3. Significant-Change Debounced Push

Continuous physical observation runs locally inside each node at **zero LLM token cost**. A node pushes an event to the Unified Event Queue (Module 01) **only** after passing a three-stage local filter:

1. **Semantic Threshold / Deadband (Hysteresis)**:
   - Numeric sensors require crossing a meaningful delta from the last reported value (for example, `>= 1.5°C` temperature shift or `< 15%` low-battery threshold) rather than firing on minor measurement jitter.
   - Voice nodes run wake-word detection and Voice Activity Detection (VAD) locally, discarding background room noise and emitting only completed spoken transcripts.
2. **Temporal Debounce & Dwell Window**:
   - Discrete state transitions (e.g., `presence: empty -> occupied` or `geofence: transit -> home`) must hold steady for a configurable dwell window (e.g., `10s`–`60s`) before emitting, preventing rapid oscillation spikes at boundary edges.
3. **Queue Coalescing (`coalesce_key`)**:
   - Ambient push events attach a deterministic `coalesce_key` (such as `"node:office-env:climate"`). If the primary session is busy when two updates arrive, the queue replaces the unread reading in place so the agent processes only the latest stabilized state.

### Example Pushed Node Envelope (Into Module 01 Queue)

Interactive voice dictation pushes at interactive priority (`priority: 10`), whereas ambient state shifts push at routine priority (`priority: 30`):

```json
{
  "id": "evt_20260501_142510_c91e",
  "ts": "2026-05-01T14:25:10Z",
  "source": "node",
  "priority": 10,
  "origin": "node:desk-mac-av:audio.input",
  "coalesce_key": null,
  "payload": {
    "node_id": "desk-mac-av",
    "capability": "audio.input",
    "event": "utterance",
    "transcript": "Check whether the staging database migration finished.",
    "audio_path": "/tmp/rin-nodes/utt_20260501_142510.wav",
    "duration_ms": 3120
  }
}
```

---

## Privacy & Hardware Consent

- **Explicit Opt-In Per Capability**: Nodes enable capture capabilities (`audio.input`, `vision.camera`, `vision.screen`) only as configured by the owner.
- **Route Trust Enforcement**: Requests originating from untrusted external IM senders (Module 06) cannot invoke `node.pull` or `node.act` on local hardware devices.

---

## Minimal Implementation Checklist

- [ ] Local Node Bus registry tracking connected nodes, capability manifests, and liveness heartbeats.
- [ ] `node.list`, `node.pull`, and `node.act` tools returning file-staged media paths and compact JSON metadata.
- [ ] Edge-side hysteresis, VAD/utterance segmentation, and temporal debounce inside pushing nodes.
- [ ] `coalesce_key` mapping from pushed node events into the Unified Event Queue (Module 01).
