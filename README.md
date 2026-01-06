
A blockchain-based marketplace enabling students and families to exchange, trade, and purchase pre-owned school uniforms through a transparent, quality-verified system powered by NFT certification.

## Overview

This platform addresses the growing cost burden of school uniforms by creating a trusted peer-to-peer exchange system. Each uniform item is tokenized as an NFT that captures comprehensive quality metrics, wear history, and condition assessments. Parents can list uniforms their children have outgrown, browse available items by size and school, and complete verified transactions with confidence.

## Core Features

### NFT-Based Uniform Certification
- Each uniform piece receives a unique NFT representing its authenticity and condition
- Quality scoring system (0-100) based on fabric integrity, color retention, and overall wear
- Immutable history tracking from manufacture through all ownership transfers
- Detailed metadata including size, school affiliation, item type, and material composition

### Marketplace Operations
- List uniforms for sale with STX pricing or mark available for direct exchange
- Search and filter inventory by school, size range, condition grade, and item category
- Escrow-protected transactions ensuring both parties fulfill obligations
- Reputation system tracking seller reliability and buyer satisfaction

### Quality Assessment System
- Multi-factor condition evaluation recorded on-chain
- Verification status indicating professional inspection completion
- Adjustment mechanisms for updating condition as items age
- Dispute resolution for quality disagreements between parties

### Exchange Mechanisms
- Direct uniform swaps between families without monetary exchange
- Partial credit systems allowing mixed cash-and-trade transactions
- Batch listing support for complete uniform sets
- Hold and reserve functionality for pending transactions

## Technical Architecture

### Data Structures
- **uniform-nft**: Core token with quality metrics, ownership, and metadata
- **listing**: Marketplace entries with pricing, availability, and seller terms
- **exchange-offer**: Peer-to-peer swap proposals with item matching
- **user-profile**: Reputation scores, transaction history, and verification status

### Key Functions
- Minting new uniform NFTs with initial quality assessment
- Creating marketplace listings with flexible pricing models
- Processing purchases through secure escrow mechanisms
- Handling direct exchanges between users
- Updating quality scores based on wear or inspection
- Managing disputes and resolution processes

## Economic Model

The platform operates on a minimal fee structure to sustain operations while keeping costs low for families. A small percentage transaction fee applies to sales, while direct exchanges between users incur no platform charges. This encourages community-driven sharing while generating revenue from commercial transactions.

## Benefits

**For Families**: Significant cost savings on mandatory uniform purchases, sustainable reuse reducing environmental impact, access to quality-verified items eliminating uncertainty.

**For Schools**: Reduced financial barriers to uniform compliance, increased participation in uniform programs, data insights on sizing and replacement patterns.

**For Communities**: Strengthened social connections through local exchanges, reduced textile waste, more equitable access to educational resources.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js environment for testing

### Installation
```bash
git clone <repository-url>
cd uniform-exchange-platform
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Usage Examples

### Minting a Uniform NFT
```clarity
(contract-call? .uniform-exchange-platform mint-uniform 
  "St. Mary's Academy" 
  "Blazer" 
  "Navy Blue" 
  "Medium" 
  u85)
```

### Listing for Sale
```clarity
(contract-call? .uniform-exchange-platform create-listing 
  u1 
  u5000000 
  true)
```

### Purchasing an Item
```clarity
(contract-call? .uniform-exchange-platform purchase-uniform u1)
```

## Smart Contract Details

The main contract handles all platform operations including NFT minting, marketplace transactions, exchange coordination, and quality management. State is maintained through comprehensive data maps tracking uniforms, listings, offers, and user profiles. Events emit for all significant actions enabling off-chain indexing and notification systems.

## Security Considerations

- All monetary transactions use escrow protection
- Quality disputes trigger holding periods before resolution
- Owner verification required for all transfer operations
- Rate limiting on minting prevents spam abuse
- Admin functions restricted to contract deployer

## Future Enhancements

- Integration with school administration systems
- Mobile application for convenient browsing and listing
- Automated quality assessment using image recognition
- Expanded to include books, supplies, and other educational items
- Community rating system for quality assessors

## License

MIT License - See LICENSE file for details

## Contact

For questions, support, or partnership inquiries, please open an issue on the repository.
