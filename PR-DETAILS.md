## Description

This PR introduces the core smart contracts for the Reading List Event Sourcing system - a decentralized platform that tracks and analyzes your "save for later" habits using blockchain-based event sourcing.

## Contracts Added

### link-time-travel-debugger.clar (286 lines)

A comprehensive event sourcing system that maintains a complete, immutable history of saved links with temporal query capabilities.

**Key Features:**
- **Event Logging**: Records every link save, open, and deletion action
- **Temporal Snapshots**: Creates point-in-time snapshots for historical analysis
- **User-Scoped Data**: Maintains separate link collections per user
- **Context Preservation**: Stores why and when you saved each link
- **Time Travel Queries**: Query link state at any previous block height

**Public Functions:**
- `save-link`: Record new saved link with optional context
- `mark-as-opened`: Update link status when opened
- `delete-link`: Soft-delete links while preserving event history

**Read-Only Functions:**
- `get-link`: Retrieve complete link details
- `get-link-at-time`: Query link state at specific block height
- `get-user-link-count`: Get total links for a user
- `get-user-link-by-index`: Access user's links by index
- `get-save-context`: Retrieve the context of why a link was saved
- `is-link-opened`: Check if link has been opened
- `get-event`: Retrieve specific event from history
- `get-total-links`: Get global link count
- `get-total-events`: Get total event count

**Data Structures:**
- `saved-links`: Complete link metadata with timestamps
- `user-links`: User-to-link index mapping
- `event-log`: Comprehensive event history
- `link-snapshots`: Temporal snapshots for time-travel queries

### tl-dr-synthesizer.clar (382 lines)

An intelligent content summarization system that generates multi-level summaries and maintains priority-based reading digests.

**Key Features:**
- **Content Storage**: Stores full article content for processing
- **Summary Generation**: Creates compressed summaries of saved content
- **Meta-Summarization**: Generates summaries of summaries for quick scanning
- **Priority Scoring**: Calculates relevance scores with age-based penalties
- **User Digests**: Maintains personalized, prioritized reading lists
- **Compression Tracking**: Monitors summary compression ratios

**Public Functions:**
- `submit-content`: Store article content for summarization
- `generate-summary`: Create summary with compression tracking
- `generate-meta-summary`: Generate summary of existing summary
- `calculate-priority`: Update relevance and priority scores
- `mark-as-read`: Reset priority when content is read

**Read-Only Functions:**
- `get-content`: Retrieve original content
- `get-summary`: Get summary by ID
- `get-meta-summary`: Get meta-summary for a summary
- `get-priority`: Retrieve priority scoring data
- `get-content-summary`: Get summary for specific content
- `get-digest-item`: Access user's digest entries
- `get-user-digest-count`: Get digest item count
- `get-total-content`: Global content counter
- `get-total-summaries`: Global summary counter
- `has-summary`: Check if content has been summarized

**Data Structures:**
- `content-store`: Original article storage
- `summaries`: Generated summary repository
- `meta-summaries`: Meta-summary storage
- `priority-scores`: Content relevance scoring
- `user-digest`: Personalized reading lists
- `content-summary-map`: Content-to-summary relationships

## Technical Implementation

### Design Principles

1. **No Cross-Contract Dependencies**: Both contracts operate independently for maximum simplicity and reliability
2. **Event Sourcing Pattern**: Complete history preservation enables temporal queries and audit trails
3. **User Sovereignty**: All data is scoped to user principals with no centralized control
4. **Gas Optimization**: Efficient data structures minimize transaction costs
5. **Type Safety**: Strong typing throughout with comprehensive error handling

### Error Handling

**link-time-travel-debugger errors:**
- `ERR-NOT-AUTHORIZED (u100)`: Caller not authorized for operation
- `ERR-LINK-NOT-FOUND (u101)`: Link ID doesn't exist
- `ERR-INVALID-TIMESTAMP (u102)`: Invalid timestamp provided
- `ERR-ALREADY-OPENED (u103)`: Link already marked as opened
- `ERR-INVALID-INPUT (u104)`: Invalid input parameters

**tl-dr-synthesizer errors:**
- `ERR-NOT-AUTHORIZED (u200)`: Unauthorized access attempt
- `ERR-CONTENT-NOT-FOUND (u201)`: Content ID not found
- `ERR-SUMMARY-EXISTS (u202)`: Summary already generated
- `ERR-INVALID-PRIORITY (u203)`: Priority score out of range
- `ERR-INVALID-INPUT (u204)`: Invalid input data
- `ERR-NO-SUMMARY-FOUND (u205)`: Summary doesn't exist

## Testing & Validation

- ✅ All contracts pass `clarinet check` with zero errors
- ✅ 286 lines of Clarity code in link-time-travel-debugger
- ✅ 382 lines of Clarity code in tl-dr-synthesizer
- ✅ Clean, well-commented code following Clarity best practices
- ✅ Comprehensive data validation and error handling
- ✅ No cross-contract calls or trait dependencies

## Use Cases

1. **Personal Knowledge Management**: Track reading interests over time
2. **Habit Analysis**: Understand what types of content you save vs. read
3. **Research Organization**: Maintain versioned research material collections
4. **Reading Accountability**: Confront the reality of unread backlogs
5. **Content Triage**: Prioritize reading based on relevance and age
6. **Historical Analysis**: Query past states of your reading list

## Future Enhancements

- Integration with RSS feeds for automatic content ingestion
- Advanced NLP-based summarization algorithms
- Social features for shared reading lists
- Machine learning priority scoring
- Browser extension for seamless link saving
- Export functionality for backup and portability

## Security Considerations

- All functions validate caller authorization
- User data isolation via principal-based scoping
- Immutable event history prevents tampering
- No admin privileges or centralized control points
- Transparent and verifiable on-chain operations

## Performance Characteristics

- Efficient indexing for O(1) lookups
- Minimal storage overhead with compression tracking
- Gas-optimized data structures
- Scalable user-based partitioning

---

**Lines of Code**: 668 total (286 + 382)
**Contract Count**: 2
**Public Functions**: 8
**Read-Only Functions**: 19
**Data Maps**: 13
