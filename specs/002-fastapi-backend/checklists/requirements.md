# Requirements Checklist: 架構重構 - FastAPI 後端服務

**Purpose**: Validate that spec.md meets quality standards before proceeding to planning
**Created**: 2025-02-08
**Feature**: [spec.md](../spec.md)

## Completeness

- [x] CHK001 All mandatory sections present (User Scenarios, Requirements, Success Criteria)
- [x] CHK002 User stories have priority assignments (P1-P4)
- [x] CHK003 Each user story has acceptance scenarios in Given/When/Then format
- [x] CHK004 Edge cases section is populated with realistic scenarios (9 edge cases)
- [x] CHK005 Key entities are defined with attributes and relationships

## Clarity

- [x] CHK006 No [NEEDS CLARIFICATION] markers remain in the spec
- [x] CHK007 Functional requirements use RFC-style MUST/MUST NOT language
- [x] CHK008 Architecture responsibility table clearly delineates App vs Backend responsibilities
- [x] CHK009 FR-011 explicitly states App MUST NOT call TDX API; distance/rush calculations use MKDirections on App side

## Testability

- [x] CHK010 Each user story has an independent test description
- [x] CHK011 Success criteria are measurable (response time, availability, binary checks)
- [x] CHK012 Acceptance scenarios are specific enough to write automated tests

## Architecture

- [x] CHK013 App端 requirements (FR-001 to FR-011b) define App as display + iCloud + MKDirections + App Attest
- [x] CHK014 後端 requirements (FR-012 to FR-021) cover TDX integration, API versioning, auth verification, rate limiting, observability
- [x] CHK015 RushInfo entity defined as App-side calculation result using MKDirections
- [x] CHK016 Data flow: TDX data via Backend API, distance/rush via App MKDirections
- [x] CHK017 MKDirections fallback to Haversine specified (FR-006a) for offline/error scenarios

## Security

- [x] CHK018 App↔Backend authentication defined: identifierForVendor + App Attest (FR-011a/011b/FR-020)
- [x] CHK019 Per-device rate limiting specified (FR-021)
- [x] CHK020 TDX API keys managed server-side only (assumptions section)

## Observability

- [x] CHK021 Structured JSON logging to CloudWatch (FR-019a)
- [x] CHK022 CloudWatch Metrics/Alarms for API response time, error rate, TDX availability (FR-019b)

## Notes

- Check items off as completed: `[x]`
- All 22 items PASS
- 4 clarification questions resolved in Session 2025-02-08
- Spec is ready for planning phase
