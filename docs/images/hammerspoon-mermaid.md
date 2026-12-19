```mermaid
flowchart TD
    subgraph Docker[Docker container · Linux]
        OC[OpenCode 2] --> N[opencode-notifier]
        N --> B[Terminal BEL]
        N --> F[Node.js notification forwarder]
        E[Environment · URL and bearer token] --> F
    end
    subgraph Host[macOS host]
        T[VS Code / iTerm2] --> S[macOS speakers]
        H[Hammerspoon HTTP receiver] --> A[Native say]
        A --> S
        M[Menu bar controls] --> H
        ST[Host startup scripts] --> H
    end
    B --> T
    F -->|Authenticated POST /notify via host.docker.internal:37421| H
```