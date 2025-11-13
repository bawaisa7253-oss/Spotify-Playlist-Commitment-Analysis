# Spotify Playlist Commitment Analysis

A blockchain-based system that audits the gap between your playlist curation ambitions and actual listening behavior.

## Overview

This smart contract system tracks the descent from carefully themed playlists to "Untitled Playlist 8" and questions why you organized 200+ playlists if you only ever hit shuffle anyway.

## Architecture

The system consists of two primary smart contracts:

### 1. Playlist Name Creativity Exhaustion Contract
Monitors and tracks the naming patterns of playlists, documenting the journey from creative, thematic names to generic numbered titles.

**Key Features:**
- Records playlist naming patterns over time
- Tracks creativity decay metrics
- Identifies when users resort to default naming conventions
- Provides historical data on naming evolution

### 2. Curated vs Shuffle Preference Paradox Contract
Analyzes the contradiction between playlist organization efforts and actual playback behavior.

**Key Features:**
- Tracks playlist organization activity
- Monitors actual listening patterns
- Calculates curation-to-shuffle ratios
- Identifies preference paradoxes

## Smart Contract Features

- **Decentralized Storage**: All playlist commitment data stored on-chain
- **Privacy-Focused**: User controls their own listening data
- **Audit Trail**: Immutable record of naming and listening patterns
- **Analytics Ready**: Built-in metrics for behavior analysis

## Technical Stack

- **Language**: Clarity
- **Framework**: Clarinet
- **Blockchain**: Stacks

## Project Structure

```
Spotify-Playlist-Commitment-Analysis/
├── contracts/
│   ├── playlist-name-creativity-exhaustion.clar
│   └── curated-vs-shuffle-preference-paradox.clar
├── tests/
├── settings/
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone https://github.com/bawaisa7253-oss/Spotify-Playlist-Commitment-Analysis.git

# Navigate to project directory
cd Spotify-Playlist-Commitment-Analysis

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Contract Interactions

### Playlist Name Creativity Exhaustion

Register a new playlist name and track creativity metrics:
```clarity
(contract-call? .playlist-name-creativity-exhaustion register-playlist-name "Untitled Playlist 8" u8)
```

### Curated vs Shuffle Preference Paradox

Log listening behavior and track paradox metrics:
```clarity
(contract-call? .curated-vs-shuffle-preference-paradox log-listening-session true u5)
```

## Use Cases

1. **Self-Awareness Tool**: Help users understand their playlist management patterns
2. **Behavioral Analytics**: Provide insights into music consumption habits
3. **Gamification**: Turn playlist organization into an engaging challenge
4. **Social Comparison**: Anonymous benchmarking against other users

## Development Roadmap

- [x] Core contract implementation
- [ ] Testing suite completion
- [ ] Frontend integration
- [ ] Analytics dashboard
- [ ] Mobile app support
- [ ] Social features

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain.

---

*Because your 200+ playlists deserve better than being ignored for the shuffle button.*
