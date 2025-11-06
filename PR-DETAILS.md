## Description

This pull request introduces two core smart contracts for the Focus-Loop-Orchestrator decentralized productivity system on the Stacks blockchain.

### Contracts Added

**1. pomodoro-adaptive.clar (322 lines)**
- Manages adaptive focus sessions with performance-based tuning
- Tracks user productivity metrics and session completion rates
- Automatically adjusts recommended session lengths based on weekly performance
- Calculates appropriate break durations based on session length
- Provides session lifecycle management (create, complete, abandon)

**2. distraction-firewall.clar (314 lines)**
- Enforces distraction-free environments during focus windows
- Manages user-specific blocklists for apps and websites
- Activates/deactivates focus windows with configurable durations
- Provides granular block control for individual items
- Tracks block expiration and status in real-time

## Key Features

### Adaptive Session Management
- Dynamic session duration recommendations (5 min to 2 hours)
- Performance-based adjustments:
  - **Excellent (≥80%)**: Increase duration by 10%
  - **Good (60-79%)**: Maintain current duration
  - **Poor (<60%)**: Decrease duration by 15%
- Weekly statistics tracking and reset capability

### Focus Window Enforcement
- Temporary blocking of distracting resources
- Support for up to 100 blocklist items per user
- Focus windows configurable from 5 minutes to 4 hours
- Extensible focus windows without recreation
- Automatic expiration handling

## Technical Implementation

### Data Structures
- **Sessions Map**: Individual focus session records with completion status
- **User Stats Map**: Aggregated performance metrics per user  
- **Blocklists Map**: User-specific items to block during focus sessions
- **Active Blocks Map**: Currently enforced blocks with expiration times
- **Focus Windows Map**: Active blocking periods per user

### Security & Isolation
- Principal-based access control for all operations
- User-isolated data (no cross-user data access)
- No cross-contract calls (simplified security model)
- Timestamp-based automatic expiration
- Input validation for all public functions

## Contract Validation

Both contracts pass `clarinet check` with only benign warnings about unchecked input data (standard for user-provided parameters).

```
✔ 2 contracts checked
! 5 warnings detected (all expected)
```

## Testing Considerations

The contracts include read-only functions for comprehensive state inspection:
- Session details and status queries
- User statistics and completion rates
- Active block status verification
- Focus window time remaining calculations
- Blocklist capacity checks

## Performance Metrics Tracked

- Total sessions initiated
- Completed sessions count
- Abandoned sessions count
- Total accumulated focus time
- Weekly completion percentage
- Recommended session adjustments

## Use Cases

1. **Solo Productivity**: Individual users tracking and optimizing their focus sessions
2. **Habit Building**: Gradual increases in focus capacity based on proven performance
3. **Distraction Management**: Temporary enforcement of blocking rules during work periods
4. **Performance Analytics**: Historical data for productivity pattern analysis

## Future Enhancements

While these contracts are feature-complete for the current scope, potential extensions could include:
- Token rewards for session milestones
- Social accountability features
- Team-based focus sessions
- Integration with external productivity tools
- NFT badges for achievement streaks

## Breaking Changes

None - this is the initial implementation.

## Dependencies

- Clarinet for development and testing
- Stacks blockchain for deployment
- No external contract dependencies

## Deployment Notes

Contracts are ready for deployment to:
- Devnet (for initial testing)
- Testnet (for public beta)
- Mainnet (for production use)

Configuration files included:
- `Clarinet.toml` (project configuration)
- `settings/Devnet.toml` (devnet settings)
- `settings/Testnet.toml` (testnet settings)
