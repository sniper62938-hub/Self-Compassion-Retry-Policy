# Self-Compassion-Retry-Policy

A Clarity smart contract system implementing exponential backoff strategies for self-criticism, featuring rate-limiting mechanisms and automated repair workflows for healthier internal dialogue patterns.

## Overview

The Self-Compassion-Retry-Policy system transforms negative self-talk into constructive action through blockchain-enforced psychological patterns. By applying software engineering resilience patterns to human cognition, this project creates an immutable framework for managing internal criticism with grace and effectiveness.

## Core Concepts

### Exponential Backoff for Self-Criticism
Just as distributed systems implement backoff strategies to handle failures gracefully, this system applies similar logic to internal criticism. When negative self-talk occurs, the system enforces increasing delays before allowing repetition, creating natural space for self-compassion.

### Token Bucket Rate Limiting
Internal monologues are managed using token bucket algorithms, preventing overwhelming cascades of negative thoughts while allowing constructive reflection at healthy rates.

### Auto-Repair Hooks
Every instance of "what went wrong?" automatically triggers "what now?" — ensuring that criticism always leads to forward motion rather than rumination.

## Smart Contracts

### negative-self-talk-rate-limiter
Implements token bucket rate limiting for internal criticism. Users can submit negative thoughts, but the contract enforces cooling-off periods that increase exponentially with repeated submissions. This prevents spiral patterns while maintaining space for genuine self-reflection.

**Key Features:**
- Dynamic token bucket management per user
- Exponential backoff calculation based on submission frequency
- Configurable refill rates and bucket capacities
- Transparent tracking of rate limit violations

### repair-action-hook
Automatically pairs critical thoughts with constructive actions. When a user logs a problem or mistake, the contract requires specification of a next action, creating an unbreakable link between criticism and forward momentum.

**Key Features:**
- Mandatory action pairing with every criticism
- Action verification and completion tracking
- Reward mechanisms for completing repair actions
- Historical tracking of problem-to-solution patterns

## Technical Architecture

### Data Structures
- **Token Buckets**: Track available "criticism tokens" per user with timestamps
- **Backoff State**: Maintain exponential delay calculations
- **Action Registry**: Link criticisms to their repair actions
- **Completion Records**: Immutable history of addressed concerns

### Security Considerations
- Principal-based access control ensures users only manage their own state
- Integer overflow protection in backoff calculations
- Validation of all input parameters
- Read-only functions for transparent state inspection

## Use Cases

1. **Personal Development**: Individuals can use these contracts to build healthier self-talk patterns with blockchain-enforced accountability
2. **Team Culture**: Organizations can deploy these patterns to encourage constructive feedback loops
3. **Educational Tools**: Demonstrates practical application of computer science concepts to human psychology
4. **Research Data**: Generate anonymized data on self-criticism patterns and intervention effectiveness

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation
```bash
git clone <repository-url>
cd Self-Compassion-Retry-Policy
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contract Interactions

### Rate Limiter Usage
```clarity
;; Submit a negative thought (subject to rate limiting)
(contract-call? .negative-self-talk-rate-limiter submit-thought "worried about deadline")

;; Check current token availability
(contract-call? .negative-self-talk-rate-limiter get-available-tokens tx-sender)
```

### Repair Hook Usage
```clarity
;; Log a problem with required repair action
(contract-call? .repair-action-hook log-problem-with-action 
  "missed deadline" 
  "break project into smaller milestones")

;; Mark action as completed
(contract-call? .repair-action-hook complete-action u1)
```

## Philosophy

This project embodies the belief that we can apply the wisdom of resilient software systems to human psychological patterns. Just as we design systems to fail gracefully, recover automatically, and learn from errors, we can design cognitive frameworks that transform criticism into growth.

The immutability of blockchain serves as a metaphor: our past mistakes and struggles are permanent parts of our history, but they don't define our trajectory. What matters is the pattern of how we respond.

## Contributing

Contributions are welcome! Whether you're interested in:
- Enhancing the Clarity contracts
- Adding new psychological patterns
- Improving documentation
- Building user interfaces

Please open an issue or submit a pull request.

## License

MIT License - Feel free to use this project as inspiration for your own self-compassion tools.

## Acknowledgments

Inspired by the intersection of:
- Site Reliability Engineering practices
- Cognitive Behavioral Therapy principles
- Blockchain's commitment to transparency and immutability
- The belief that technology can support human flourishing

---

*Remember: Every system has bugs. Every person makes mistakes. What matters is the retry strategy.*
