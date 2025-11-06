# Reading List Event Sourcing

A decentralized reading list management system built on Stacks blockchain that uses event sourcing to track every article you save but never read.

## Overview

Reading List Event Sourcing is a blockchain-based system that implements event sourcing patterns to maintain a complete history of your "save for later" actions. It provides powerful tools to analyze your reading habits and generate insights about content you've collected over time.

## Features

### Link Time Travel Debugger
- **Event Replay**: Step through the exact moment you decided an article was important
- **Temporal Queries**: Query your reading list at any point in time
- **Context Preservation**: Maintains metadata about when and why you saved each link
- **Historical Analysis**: Track patterns in your saving behavior

### TL;DR Synthesizer
- **Smart Summaries**: Automatically generates summaries of articles you've saved
- **Meta-Summarization**: Creates summaries of summaries for quick skimming
- **Priority Scoring**: Ranks saved content by relevance and age
- **Digest Generation**: Produces daily/weekly digests of your unread content

## Architecture

The system consists of two main smart contracts:

1. **link-time-travel-debugger.clar** - Handles event storage, replay, and temporal queries
2. **tl-dr-synthesizer.clar** - Manages summary generation and content analysis

Both contracts operate independently without cross-contract calls, ensuring maximum simplicity and reliability.

## Use Cases

- **Personal Knowledge Management**: Track what you find interesting over time
- **Reading Habit Analysis**: Understand your content consumption patterns
- **Accountability Tool**: Confront the reality of your unread backlog
- **Research Organization**: Maintain versioned collections of research materials

## Data Model

### Saved Link Event
```clarity
{
  user: principal,
  url: (string-ascii 256),
  title: (string-utf8 128),
  saved-at: uint,
  context: (optional (string-utf8 256)),
  opened: bool
}
```

### Summary Entry
```clarity
{
  link-id: uint,
  summary: (string-utf8 512),
  summary-of-summary: (string-utf8 256),
  generated-at: uint,
  priority-score: uint
}
```

## Smart Contract Functions

### Link Time Travel Debugger
- `save-link`: Record a new saved link event
- `mark-as-opened`: Update link open status
- `get-link-at-time`: Query link state at specific block height
- `replay-events`: Replay all events for a user
- `get-save-context`: Retrieve why you saved a specific link

### TL;DR Synthesizer
- `submit-content`: Store article content for summarization
- `generate-summary`: Create summary of saved content
- `generate-meta-summary`: Create summary of existing summary
- `calculate-priority`: Compute relevance score
- `get-digest`: Retrieve prioritized list of unread items

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/yourusername/Reading-List-Event-Sourcing.git

# Navigate to project directory
cd Reading-List-Event-Sourcing

# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```

### Development

```bash
# Create a new contract
clarinet contract new contract-name

# Run Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Testing

The project includes comprehensive unit tests for all contract functions:

```bash
# Run all tests
npm test

# Run specific test file
npm test -- link-time-travel-debugger.test.ts
```

## Security Considerations

- All user data is associated with their principal address
- No admin privileges or centralized control
- Events are immutable once recorded
- Summary generation is transparent and verifiable

## Roadmap

- [ ] Integration with RSS feeds
- [ ] Browser extension for easy link saving
- [ ] Machine learning-powered priority scoring
- [ ] Social features for shared reading lists
- [ ] Export functionality for backup

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - See LICENSE file for details

## Contact

For questions and support, please open an issue on GitHub.

---

*Built with Clarity and Clarinet on Stacks blockchain*
