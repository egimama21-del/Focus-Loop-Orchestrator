# Focus-Loop-Orchestrator

A decentralized productivity system built on the Stacks blockchain using Clarity smart contracts. This project automates deep-work sessions with adaptive breaks, providing a trustless mechanism for managing focus sessions and productivity metrics.

## Overview

Focus-Loop-Orchestrator enables users to create and manage focus sessions with intelligent break scheduling. The system adapts to individual performance patterns and can enforce distraction-free environments through configurable blocklists.

## Features

### Pomodoro Adaptive Contract
- **Dynamic Session Management**: Create and track focus sessions with customizable durations
- **Performance-Based Tuning**: Adjusts session lengths based on weekly productivity metrics
- **Completion Tracking**: Records successful focus sessions and calculates completion rates
- **Weekly Analytics**: Aggregates performance data to optimize future sessions
- **Break Calculation**: Automatically determines appropriate break lengths based on session duration

### Distraction Firewall Contract
- **App/Site Blocking**: Temporarily restricts access to distracting applications and websites
- **Focus Window Enforcement**: Manages active blocking periods aligned with focus sessions
- **Configurable Blocklists**: Users maintain personalized lists of distracting resources
- **Automatic Expiration**: Blocks automatically lift when focus sessions end
- **Block Status Verification**: Query active blocks and their expiration times

## Smart Contracts

### `pomodoro-adaptive.clar`
Manages adaptive focus sessions with performance tracking:
- Session creation with custom durations
- Session completion and abandonment handling
- Weekly performance metrics calculation
- Adaptive session length recommendations
- Break duration calculations

### `distraction-firewall.clar`
Enforces distraction-free environments during focus sessions:
- Blocklist management (add/remove items)
- Focus window activation with expiration
- Real-time block status checking
- Automatic block cleanup on session end
- User-specific blocklist isolation

## Architecture

```
Focus-Loop-Orchestrator/
├── contracts/
│   ├── pomodoro-adaptive.clar
│   └── distraction-firewall.clar
├── tests/
├── settings/
├── Clarinet.toml
└── README.md
```

## Data Structures

### Pomodoro Adaptive
- **Sessions Map**: Tracks individual focus sessions with start time, duration, and completion status
- **User Stats Map**: Aggregates weekly performance metrics per user
- **Session Counter**: Global unique identifier for sessions

### Distraction Firewall
- **Blocklist Map**: User-specific lists of blocked items
- **Active Blocks Map**: Currently enforced blocks with expiration timestamps
- **User Block Counter**: Tracks number of items per user

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment
- Node.js (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Focus-Loop-Orchestrator

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Usage Examples

#### Starting a Focus Session
```clarity
;; Create a 25-minute focus session
(contract-call? .pomodoro-adaptive create-session u1500)
```

#### Completing a Session
```clarity
;; Mark session as completed
(contract-call? .pomodoro-adaptive complete-session u1)
```

#### Adding to Blocklist
```clarity
;; Block Twitter during focus sessions
(contract-call? .distraction-firewall add-to-blocklist "twitter.com")
```

#### Activating Focus Window
```clarity
;; Activate blocks for 25 minutes
(contract-call? .distraction-firewall activate-focus-window u1500)
```

## Performance Metrics

The system tracks:
- Total sessions completed
- Total sessions abandoned
- Weekly completion rate
- Average session duration
- Recommended session adjustments

## Security Considerations

- Each user maintains isolated session data and blocklists
- No cross-contract calls to maintain simplicity
- Timestamp-based expiration prevents stale blocks
- Principal-based access control for all operations

## Development

### Testing
```bash
clarinet test
```

### Checking Syntax
```bash
clarinet check
```

### Console Testing
```bash
clarinet console
```

## Roadmap

- [ ] Implement session rewards mechanism
- [ ] Add social accountability features
- [ ] Integrate with productivity analytics
- [ ] Support team-based focus sessions
- [ ] Mobile application integration

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License - See LICENSE file for details

## Contact

For questions or suggestions, please open an issue on GitHub.
