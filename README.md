# Productivity Paradox Documentation System

A blockchain-based system for tracking and analyzing the modern workplace paradox: the time spent organizing productivity systems versus actual productive work.

## Overview

The Productivity Paradox Documentation System uses smart contracts to monitor and document the growing disconnect between productivity tools and actual productivity. This system tracks nested to-do list creation and notification management fatigue, providing transparency and accountability in workplace productivity metrics.

## Problem Statement

In the digital workplace, professionals often spend more time:
- Creating and organizing productivity systems than doing actual work
- Managing notifications and tools designed to "save time"
- Building meta-systems to track other systems

This project provides blockchain-based transparency to quantify and analyze these patterns.

## Smart Contracts

### 1. Todo List Inception Tracker (`todo-list-inception-tracker.clar`)

Monitors the recursive nature of modern productivity tools by tracking:
- Number of nested to-do lists created
- Depth of list hierarchies
- Time spent organizing versus executing tasks
- Meta-task creation patterns

**Key Features:**
- Create and track nested to-do lists with parent-child relationships
- Record timestamps and completion status
- Calculate inception depth metrics
- Generate productivity paradox reports

### 2. Notification Silencer Fatigue Monitor (`notification-silencer-fatigue-monitor.clar`)

Measures the psychological and time cost of managing workplace notifications:
- Daily notification dismissal counts
- Peak notification times
- Cumulative fatigue scoring
- Productivity impact analysis

**Key Features:**
- Log notification events with timestamps
- Track dismissal patterns by hour
- Calculate fatigue scores based on notification volume
- Generate daily and weekly fatigue reports

## Architecture

```
Productivity-Paradox-Documentation-System/
├── contracts/
│   ├── todo-list-inception-tracker.clar
│   └── notification-silencer-fatigue-monitor.clar
├── tests/
│   ├── todo-list-inception-tracker.test.ts
│   └── notification-silencer-fatigue-monitor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- Node.js v16 or higher (for testing)
- Git

### Setup

1. Clone the repository:
```bash
git clone https://github.com/zafaniyawuta-cyber/Productivity-Paradox-Documentation-System.git
cd Productivity-Paradox-Documentation-System
```

2. Install dependencies:
```bash
npm install
```

3. Verify contracts:
```bash
clarinet check
```

## Usage

### Running Tests

```bash
npm test
```

### Local Development

Start the Clarinet console:
```bash
clarinet console
```

### Deploying Contracts

Deploy to devnet:
```bash
clarinet integrate
```

Deploy to testnet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply -p <deployment-plan>
```

## Contract Interactions

### Todo List Inception Tracker

**Create a root task:**
```clarity
(contract-call? .todo-list-inception-tracker create-task u0 "Organize productivity system")
```

**Create a nested task:**
```clarity
(contract-call? .todo-list-inception-tracker create-task u1 "Create sub-list for organizing")
```

**Get inception depth:**
```clarity
(contract-call? .todo-list-inception-tracker get-task-depth u5)
```

### Notification Silencer Fatigue Monitor

**Log a notification dismissal:**
```clarity
(contract-call? .notification-silencer-fatigue-monitor log-dismissal "slack" u9)
```

**Get daily fatigue score:**
```clarity
(contract-call? .notification-silencer-fatigue-monitor get-daily-fatigue-score tx-sender u1734796800)
```

**Check if pre-9AM fatigue threshold exceeded:**
```clarity
(contract-call? .notification-silencer-fatigue-monitor check-morning-threshold tx-sender)
```

## Data Models

### Task Structure
- `task-id`: Unique identifier
- `parent-id`: Parent task ID (0 for root tasks)
- `description`: Task description
- `creator`: Principal who created the task
- `created-at`: Block height timestamp
- `completed`: Boolean completion status
- `depth`: Nesting level

### Notification Event Structure
- `user`: Principal who dismissed notification
- `timestamp`: Block height
- `hour`: Hour of day (0-23)
- `source`: Notification source (e.g., "slack", "email")
- `fatigue-score`: Calculated impact score

## Metrics and Analytics

### Productivity Paradox Score
Calculated as: `(time-spent-organizing / time-spent-executing) * 100`

### Fatigue Score Formula
```
fatigue-score = base-score * time-multiplier * volume-multiplier
- base-score: 1 per notification
- time-multiplier: 2.5x for notifications before 9 AM
- volume-multiplier: 1.5x when count exceeds 47 in a day
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## Testing

The project uses Vitest for testing. Run the test suite:

```bash
npm run test
```

For test coverage:
```bash
npm run test:coverage
```

## License

MIT License - see LICENSE file for details

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) and the Stacks blockchain ecosystem.

## Roadmap

- [ ] Integration with popular productivity tools APIs
- [ ] Machine learning models for fatigue prediction
- [ ] Visual dashboards for productivity metrics
- [ ] Mobile app for real-time tracking
- [ ] Community benchmarking features

## Contact

Project Link: [https://github.com/zafaniyawuta-cyber/Productivity-Paradox-Documentation-System](https://github.com/zafaniyawuta-cyber/Productivity-Paradox-Documentation-System)

---

**Note:** This system is designed for awareness and analysis. It does not solve productivity paradoxes but provides transparency to recognize and address them.
