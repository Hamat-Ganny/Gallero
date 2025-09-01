# ArtGallery - Digital Art Collection Management Smart Contract

A comprehensive digital art collection management system built for the Stacks blockchain. This smart contract enables curators to create, manage, and showcase digital art collections with granular access control and edition management.

## Overview

ArtGallery is a smart contract that allows art curators to establish digital collections, add artworks with edition sizes, manage access privileges, and control exhibition status. Each collection is owned by a curator who has full control over their collection's contents and access permissions.

## Features

- **Collection Management**: Create and manage multiple art collections
- **Artwork Edition Control**: Add artworks with configurable edition sizes and allocation ratios
- **Access Control**: Set granular permissions for browsing, acquiring, and curating
- **Exhibition Status**: Open and close exhibitions dynamically
- **Commission System**: Built-in gallery commission structure (default 3.5%)
- **Curator Registry**: Track all collections by curator
- **Market Valuation**: Track artwork market values and appraisal dates

## Contract Architecture

The contract uses several data maps to organize information:

- `art-collections`: Main collection metadata
- `collection-artworks`: Individual artwork details within collections
- `curator-collections`: Maps curators to their collection IDs
- `artwork-registry`: Global artwork registry (structure defined but not implemented)
- `collection-privileges`: Access control for collections

## Getting Started

### Prerequisites

- Stacks wallet with STX tokens
- Access to a Stacks blockchain node or testnet
- Clarity smart contract development environment

### Deployment

Deploy the contract to Stacks blockchain using your preferred deployment method. The deploying address becomes the `GALLERY-CURATOR` with administrative privileges.

## API Reference

### Public Functions

#### `establish-collection`
Creates a new art collection.

```clarity
(establish-collection (title (string-ascii 64)) (theme (string-ascii 256)))
```

**Parameters:**
- `title`: Collection title (1-64 characters)
- `theme`: Collection theme description (up to 256 characters)

**Returns:** `(ok collection-id)` or error

**Example:**
```clarity
(contract-call? .artgallery establish-collection "Modern Abstracts" "Contemporary abstract digital art pieces")
```

#### `add-artwork-to-collection`
Adds an artwork to an existing collection.

```clarity
(add-artwork-to-collection (collection-id uint) (piece-name (string-ascii 12)) (artist-name (string-ascii 64)) (edition-size uint) (allocation-ratio uint))
```

**Parameters:**
- `collection-id`: Target collection ID
- `piece-name`: Artwork name (up to 12 characters)
- `artist-name`: Artist's name (up to 64 characters)
- `edition-size`: Number of editions available
- `allocation-ratio`: Allocation ratio (0-10000, representing 0-100%)

**Returns:** `(ok artwork-id)` or error

#### `update-edition-size`
Updates the edition size of an existing artwork.

```clarity
(update-edition-size (collection-id uint) (artwork-id uint) (new-size uint))
```

#### `remove-artwork-from-collection`
Removes an artwork from a collection.

```clarity
(remove-artwork-from-collection (collection-id uint) (artwork-id uint))
```

#### `set-collection-privileges`
Sets access privileges for a visitor to a collection.

```clarity
(set-collection-privileges (collection-id uint) (visitor principal) (can-browse bool) (can-acquire bool) (can-curate bool))
```

**Parameters:**
- `can-browse`: Permission to view collection
- `can-acquire`: Permission to acquire artworks
- `can-curate`: Permission to curate collection

#### `close-exhibition` / `reopen-exhibition`
Controls exhibition status of a collection.

```clarity
(close-exhibition (collection-id uint))
(reopen-exhibition (collection-id uint))
```

#### `set-gallery-commission`
**Admin only**: Sets the gallery commission rate.

```clarity
(set-gallery-commission (new-commission uint))
```

### Read-Only Functions

#### `get-collection`
Retrieves collection details.

```clarity
(get-collection (collection-id uint))
```

**Returns:**
```clarity
{
  curator: principal,
  title: (string-ascii 64),
  theme: (string-ascii 256),
  total-pieces: uint,
  established-at: uint,
  is-exhibited: bool
}
```

#### `get-collection-artwork`
Retrieves artwork details from a collection.

```clarity
(get-collection-artwork (collection-id uint) (artwork-id uint))
```

#### `get-curator-collections`
Lists all collection IDs for a curator.

```clarity
(get-curator-collections (curator principal))
```

#### `can-access-collection`
Checks if a visitor can access a collection.

```clarity
(can-access-collection (collection-id uint) (visitor principal))
```

#### Utility Functions
- `get-gallery-commission`: Returns current commission rate
- `get-next-collection-id`: Returns next available collection ID
- `get-next-artwork-id`: Returns next available artwork ID
- `get-gallery-curator`: Returns the gallery curator address

## Data Structures

### Collection Structure
```clarity
{
  curator: principal,           // Collection owner
  title: (string-ascii 64),    // Collection title
  theme: (string-ascii 256),   // Collection theme
  total-pieces: uint,          // Total artwork pieces
  established-at: uint,        // Block height when created
  is-exhibited: bool          // Exhibition status
}
```

### Artwork Structure
```clarity
{
  piece-name: (string-ascii 12),  // Artwork name
  artist-name: (string-ascii 64), // Artist name
  edition-size: uint,             // Available editions
  allocation-ratio: uint,         // Allocation percentage (basis points)
  market-value: uint,            // Current market value
  last-appraised: uint           // Last appraisal block height
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u200 | `ERR-CURATOR-ONLY` | Action restricted to gallery curator |
| u201 | `ERR-UNAUTHORIZED-ACCESS` | User lacks required permissions |
| u202 | `ERR-COLLECTION-NOT-FOUND` | Collection does not exist |
| u203 | `ERR-ARTWORK-NOT-FOUND` | Artwork not found in collection |
| u204 | `ERR-INSUFFICIENT-INVENTORY` | Not enough inventory available |
| u205 | `ERR-INVALID-QUANTITY` | Invalid quantity specified |
| u206 | `ERR-COLLECTION-EXISTS` | Collection already exists |
| u207 | `ERR-INVALID-RATIO` | Invalid ratio specified |
| u208 | `ERR-ARTWORK-EXISTS` | Artwork already exists |

## Usage Examples

### Creating a Collection and Adding Artwork

```clarity
;; 1. Establish a new collection
(contract-call? .artgallery establish-collection 
  "Digital Dreamscapes" 
  "Surreal digital landscapes exploring the intersection of technology and nature")

;; 2. Add artwork to the collection
(contract-call? .artgallery add-artwork-to-collection 
  u1              ;; collection-id
  "Neon Forest"   ;; piece-name
  "Alice Digital" ;; artist-name
  u50             ;; edition-size
  u2500)          ;; allocation-ratio (25%)

;; 3. Grant viewing access to a user
(contract-call? .artgallery set-collection-privileges 
  u1                    ;; collection-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; visitor
  true                  ;; can-browse
  false                 ;; can-acquire
  false)                ;; can-curate
```

### Querying Collection Data

```clarity
;; Get collection details
(contract-call? .artgallery get-collection u1)

;; Check if user can access collection
(contract-call? .artgallery can-access-collection 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get all collections for a curator
(contract-call? .artgallery get-curator-collections tx-sender)
```

## Security Considerations

1. **Curator Authority**: Collection curators have full control over their collections. Ensure trusted curators only.

2. **Access Control**: The privilege system allows fine-grained control but requires careful management to prevent unauthorized access.

3. **Edition Size Limits**: No built-in limits on edition sizes - curators should use reasonable values.

4. **Commission Limits**: Gallery commission is capped at 10% (1000 basis points) to prevent excessive fees.

5. **Exhibition Status**: Only open exhibitions allow modifications. Use this to "freeze" collections when needed.

## Development

### Testing

Create comprehensive tests covering:
- Collection creation and management
- Artwork addition and modification
- Access control scenarios
- Error conditions
- Edge cases with large edition sizes

### Gas Optimization

The contract is optimized for:
- Minimal storage reads/writes
- Efficient data structure usage
- Batch operations where possible

### Future Enhancements

Potential improvements could include:
- Artwork transfer functionality
- Marketplace integration
- Royalty distribution
- Collection statistics and analytics
- Enhanced metadata storage