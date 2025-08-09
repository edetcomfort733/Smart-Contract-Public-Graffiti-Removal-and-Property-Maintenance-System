# Smart Contract Public Graffiti Removal and Property Maintenance System

A comprehensive Clarity smart contract system for coordinating public property maintenance, graffiti removal, and community beautification efforts.

## System Overview

This system consists of five interconnected smart contracts that manage different aspects of public property maintenance:

### 1. Graffiti Removal Contract (`graffiti-removal.clar`)
- Manages rapid response teams for graffiti cleanup on public property
- Tracks graffiti reports with location, severity, and cleanup status
- Assigns cleanup teams and tracks completion times
- Maintains performance metrics for response teams

### 2. Abandoned Property Maintenance Contract (`abandoned-property.clar`)
- Coordinates cleanup and maintenance of vacant lots and buildings
- Tracks property conditions and maintenance schedules
- Manages contractor assignments and work completion
- Monitors property improvement over time

### 3. Illegal Dumping Enforcement Contract (`illegal-dumping.clar`)
- Monitors and manages cleanup of illegal waste disposal in public areas
- Tracks dumping incidents with evidence and location data
- Coordinates enforcement actions and cleanup efforts
- Maintains violation records and penalty tracking

### 4. Property Code Enforcement Contract (`property-code-enforcement.clar`)
- Ensures private property owners maintain their buildings and landscaping
- Manages code violation reports and enforcement actions
- Tracks compliance timelines and penalty assessments
- Coordinates with property owners for resolution

### 5. Community Beautification Contract (`community-beautification.clar`)
- Coordinates volunteer cleanup events and neighborhood improvement projects
- Manages volunteer registration and event scheduling
- Tracks community participation and project outcomes
- Rewards active community members with recognition tokens

## Key Features

- **Decentralized Coordination**: Each contract operates independently while maintaining data integrity
- **Transparent Tracking**: All activities are recorded on-chain for public accountability
- **Performance Metrics**: Built-in analytics for measuring system effectiveness
- **Community Engagement**: Incentive systems for volunteer participation
- **Administrative Controls**: Proper access controls for system management

## Contract Architecture

### Data Structures
- **Reports**: Standardized incident reporting across all contracts
- **Assignments**: Task assignment and tracking system
- **Performance Metrics**: Response times, completion rates, and quality scores
- **User Roles**: Admin, coordinator, worker, and community member roles

### Core Functions
- **Reporting**: Submit new incidents or violations
- **Assignment**: Assign tasks to appropriate teams or individuals
- **Tracking**: Monitor progress and completion status
- **Analytics**: Generate performance reports and metrics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies:
   \`\`\`bash
   npm install
   \`\`\`

3. Run tests:
   \`\`\`bash
   npm test
   \`\`\`

4. Deploy contracts:
   \`\`\`bash
   clarinet deploy
   \`\`\`

## Usage Examples

### Reporting Graffiti
\`\`\`clarity
(contract-call? .graffiti-removal report-graffiti
"Main St & 1st Ave"
u3
"Large tag on building wall")
\`\`\`

### Scheduling Community Event
\`\`\`clarity
(contract-call? .community-beautification create-event
"Park Cleanup Day"
u1640995200
"Central Park cleanup and landscaping")
\`\`\`

### Reporting Code Violation
\`\`\`clarity
(contract-call? .property-code-enforcement report-violation
'SP1234567890ABCDEF
"Overgrown vegetation"
u2)
\`\`\`

## Testing

The system includes comprehensive tests using Vitest:

- Unit tests for each contract function
- Integration tests for cross-contract workflows
- Performance tests for system scalability
- Security tests for access controls

Run the test suite:
\`\`\`bash
npm test
\`\`\`

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or issues, please open a GitHub issue or contact the development team.
