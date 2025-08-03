# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] – 2025-08-01
### Added
* First public release of **eventstore_ruby** – a 100 % feature-parity port of the `@eventstore-typescript` library.
* Core value objects: `Event`, `EventRecord`, `EventFilter`, `QueryResult`.
* In-memory infrastructure:
  * `EventStream` (append-only log)
  * `ReadWriteLockFIFO` (fair RW lock)
  * `MemoryEventStore` with optimistic locking.
  * `MemoryEventStreamNotifier` for real-time subscriptions.
* PostgreSQL store:
  * DDL helpers (`schema.rb`)
  * SQL builders (`query.rb`, `insert.rb`)
  * Data mappers (`transform.rb`)
  * `PostgresEventStore` (optimistic locking, auto-notification, database initialisation helper).
* Query tooling: recursive predicate matching in `QueryProcessor`.
* Example Banking CLI app with fully-featured domain (open / list / deposit / withdraw / transfer / analytics) and rebuild commands.
* Extensive Minitest suite mirroring original Jest tests.
* Documentation (README) with quick-start instructions.

### Changed
* None – first release.

### Fixed
* N/A 