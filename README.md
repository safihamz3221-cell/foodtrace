
## Overview

FoodTrace implements a comprehensive food traceability system that tracks food products through every stage of the supply chain:

- **Farm/Producer Registration**: Farmers and producers can register their facilities and certifications
- **Product Creation**: Initial product creation with origin details, batch information, and certifications
- **Supply Chain Tracking**: Track product movement through processors, distributors, retailers
- **Quality Assurance**: Record quality checks, temperature monitoring, and safety inspections
- **Consumer Verification**: End consumers can verify product authenticity and trace complete journey
- **Recall Management**: Efficient product recall system in case of safety issues

## Features

### Core Functionality
- **Product Registration**: Register new food products with complete origin information
- **Supply Chain Events**: Record each step in the food's journey with timestamps and locations
- **Quality Tracking**: Monitor temperature, storage conditions, and quality metrics
- **Batch Management**: Track products by batches for better recall management
- **Certification Tracking**: Record and verify organic, fair-trade, and other certifications
- **Participant Management**: Register and manage farmers, processors, distributors, and retailers

### Smart Contract Features
- **Immutable Records**: All food tracking data stored permanently on blockchain
- **Access Control**: Role-based permissions for different supply chain participants
- **Event Logging**: Comprehensive logging of all supply chain events
- **Data Integrity**: Cryptographic verification of all recorded data
- **Efficient Queries**: Optimized data structures for fast product lookups

## Architecture

### Data Structures
- **Products**: Core product information with unique identifiers
- **Participants**: Supply chain actors (farmers, processors, distributors, retailers)
- **Events**: Supply chain events (harvested, processed, shipped, received)
- **Batches**: Batch information for efficient recall management
- **Certifications**: Organic, fair-trade, and other quality certifications

### Smart Contract Functions
- Product registration and updates
- Supply chain event recording
- Participant management
- Quality assurance tracking
- Batch and recall management
- Consumer verification queries

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet/) installed
- Node.js and npm/yarn
- Stacks CLI (optional)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd foodtrace
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage

#### For Producers/Farmers
1. Register as a participant in the system
2. Create product entries when harvesting
3. Record quality metrics and certifications
4. Transfer products to next supply chain participant

#### For Supply Chain Participants
1. Register with appropriate role (processor, distributor, retailer)
2. Receive products from previous participant
3. Record processing/handling events
4. Transfer to next participant with updated information

#### For Consumers
1. Scan product QR code or enter product ID
2. View complete supply chain journey
3. Verify certifications and quality metrics
4. Report issues if needed

## Contract Functions

### Core Functions
- `register-participant`: Register new supply chain participant
- `create-product`: Create new food product entry
- `record-event`: Record supply chain event
- `transfer-product`: Transfer product between participants
- `add-quality-check`: Add quality assurance data
- `get-product-info`: Retrieve product information
- `get-product-history`: Get complete product journey
- `initiate-recall`: Start product recall process

### Read-Only Functions
- `get-participant-info`: Get participant details
- `get-product-by-id`: Retrieve product by unique ID
- `get-events-for-product`: Get all events for a product
- `verify-certification`: Verify product certifications
- `check-product-status`: Check current product status

## Data Models

### Product Structure
```clarity
{
  id: uint,
  name: (string-ascii 100),
  producer-id: principal,
  batch-id: (string-ascii 50),
  origin-location: (string-ascii 100),
  harvest-date: uint,
  product-type: (string-ascii 50),
  certifications: (list 10 (string-ascii 50)),
  current-owner: principal,
  status: (string-ascii 20)
}
```

### Event Structure
```clarity
{
  product-id: uint,
  event-type: (string-ascii 50),
  participant: principal,
  location: (string-ascii 100),
  timestamp: uint,
  details: (string-ascii 500),
  quality-data: (optional {...})
}
```

## Testing

Run the test suite:
```bash
clarinet test
```

Individual test files:
```bash
clarinet test tests/food-trace_test.ts
```

## Security Considerations

- **Access Control**: Only authorized participants can modify product data
- **Data Integrity**: All modifications are logged and traceable
- **Immutable Records**: Historical data cannot be altered
- **Role-Based Permissions**: Different access levels for different participants

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue in the GitHub repository
- Contact the development team
- Check the documentation at [docs link]

## Roadmap

- [ ] Mobile app integration
- [ ] IoT sensor integration
- [ ] Multi-language support
- [ ] Advanced analytics dashboard
- [ ] Integration with major retailers
- [ ] Regulatory compliance features

---

**FoodTrace** - Bringing transparency to the food supply chain, one product at a time. 🍎🚛🏪