# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Common Development Commands

### Building the project

```bash
# Default build (using H2 database)
mvn clean package

# Build without running tests (faster)
mvn clean package -DskipTests=true

# Build with Oracle database profile
mvn clean package -P bdd-oracle

# Build with code coverage metrics
mvn clean package -P bdd-h2,metriques-clover
```

### Running tests

```bash
# Run all tests (with H2 database)
mvn test -P bdd-h2

# Run tests for specific package
mvn test -Dtest=fr.parcoursup.algos.ordreappel.algo.**

# Run single test class
mvn test -Dtest=fr.parcoursup.algos.ordreappel.algo.TestOrdreAppel

# Run tests with Oracle database (requires Docker service)
mvn test -P bdd-oracle
```

### Running examples ("bac à sable")

```bash
# Order calculation example with JSON
mvn exec:java -Dexec.mainClass="fr.parcoursup.algos.bacasable.ordreappel.DemoOrdreAppelJson" -Dexec.args="./src/test/java/fr/parcoursup/algos/bacasable/algoOrdreAppelEntree.json test-exe/tmp/sortie.json"

# Proposals calculation example with database
mvn clean activejdbc-instrumentation:instrument exec:java -Dexec.mainClass="fr.parcoursup.algos.bacasable.propositions.DemoPropositionsBdd"

# Order calculation with database
mvn exec:java -Dexec.mainClass="fr.parcoursup.algos.bacasable.ordreappel.DemoOrdreAppelBdd"
```

## High-Level Architecture

This codebase implements the core algorithms used by Parcoursup, the French national platform for pre-enrollment in higher education. The system handles millions of applications annually through two main algorithmic components:

### Core Algorithm Modules

1. **Order Calculation (Ordre d'Appel)** - `fr.parcoursup.algos.ordreappel`
   - Determines the order in which candidates are called for each formation
   - Takes into account quotas for different candidate categories (boursiers, etc.)
   - Main entry point: `AlgoOrdreAppel.calcule()`

2. **Proposal Calculation (Propositions)** - `fr.parcoursup.algos.propositions`
   - Calculates daily admission proposals sent to candidates
   - Manages internat (dormitory) assignments
   - Implements automatic responder and automatic resignation features
   - Main entry point: `AlgoPropositions.calcule()`

### Data Access Layer

The system supports multiple data sources through abstraction:

- **SQL Connectors** (`ConnecteurDonneesAppelSQL`, `ConnecteurDonneesPropositionsSQL`) - Production database access
- **XML/JSON Connectors** - Used for testing and sandbox environments
- **ORM Layer** (`fr.parcoursup.algos.bacasable.peuplementbdd`) - ActiveJDBC-based object mapping for test scenarios

### Database Schema

The system uses either H2 (default for development) or Oracle databases. Key tables include:
- `G_CAN` - Candidates
- `A_ADM` - Admission proposals
- `C_GRP` - Classification groups
- `A_REC_GRP_INT` - Internat groups

Database setup scripts are in `db-setup/`. H2 databases are auto-created at `./h2/bacasable.mv.db` and `./h2/tests.mv.db`.

### Production Entry Points

- `CalculOrdreAppelProd` - Main procedure for order calculation in production
- `EnvoiPropositionsProd` - Main procedure for proposal calculation in production

Both read configuration from database and write results back to database tables.

### Testing Infrastructure

- Unit tests in `src/test/java/` mirror the main package structure
- "Bac à sable" (sandbox) examples demonstrate API usage at different levels
- Coverage reports generated with Clover (when using `-P metriques-clover`)

## Key Implementation Notes

- The project requires Java 11+ and Maven
- ActiveJDBC instrumentation is required for ORM functionality (automatically handled by Maven)
- Algorithms include extensive validation to ensure data integrity
- PL/SQL verification code is also included in `plsql/` directory for cross-checking calculations

## Detailed Algorithm Documentation

### 1. Ordre d'Appel Algorithm (Order Calculation)

**Purpose**: Reorders the pedagogical ranking to ensure social diversity quotas are met at each step.

**Key Components**:
- **Input**: Pedagogical ranking + social quotas from database (GroupeClassement.java:48-62)
- **Quotas**:
  - `tauxMinBoursiersPourcents`: minimum percentage of scholarship holders (stored in `A_REC.A_RC_TAU_BRS_REC`)
  - `tauxMinDuSecteurPourcents`: minimum percentage of local residents (derived from `A_REC.A_RC_TAU_NON_RES_REC`)
- **4 candidate queues** (VoeuClasse.java:33-37):
  - BOURSIER_DU_SECTEUR (scholarship + local)
  - BOURSIER_HORS_SECTEUR (scholarship + non-local)
  - NON_BOURSIER_DU_SECTEUR (non-scholarship + local)
  - NON_BOURSIER_HORS_SECTEUR (neither)

**Algorithm Logic** (GroupeClassement.java:139-227):
1. Sort candidates into 4 FIFO queues by type while preserving initial ranking
2. For each position in final order:
   - Calculate if quotas are at risk (lines 190-196):
     ```java
     contrainteTauxBoursier = (nbBoursiersAppeles * 100 < tauxMinBoursiersPourcents * (1 + nbAppeles))
     contrainteTauxResident = (nbResidentsAppeles * 100 < tauxMinDuSecteurPourcents * (1 + nbAppeles))
     ```
   - Select best-ranked eligible candidate (selectionnerMeilleurVoeu method, lines 70-136)
   - If both constraints conflict: prioritize scholarship quota over geographic quota
   - Update counters and continue

**Important**: Quotas are NOT hardcoded. Real values come from production database (ConnecteurDonneesAppelSQL.java:86-97).

### 2. Propositions Algorithm (Daily Proposal Calculation)

**Purpose**: Calculate daily admission proposals while managing capacity constraints.

**Key Components**:
- **Iterative process** with two nested loops (AlgoPropositions.java:92-188):
  1. Outer loop: Adjusts internat capacity bars
  2. Inner loop: Applies automatic responses and resignations

**Main Process** (CalculPropositionsEtDemissions.java:38-178):
1. Calculate proposals for groups without internat constraints
2. Calculate proposals for internat groups without ranking
3. Calculate proposals for ranked internat groups (using admission bars)
4. Apply automatic responder (if enabled)
5. Apply automatic resignations for ordered wishes (GDD phase)
6. Loop until stabilization (no more places freed)

**Internat Management** (AlgoPropositions.java:141-171):
- If overcapacity detected in an internat with new proposals:
  - Decrease admission bar based on overcapacity
  - Recalculate all proposals with new bars
  - Repeat until no overcapacity

**Key Features**:
- **Automatic Responder** (RepondeurAutomatique.java): Accepts/rejects based on candidate preferences
- **Automatic Resignations** (DemissionAutoVoeuxOrdonnes.java): Frees lower-ranked wishes when better offer accepted
- **Dynamic Convergence**: System iterates until stable state reached

### 3. Data Flow

```
Ministry defines quotas → Stored in A_REC table → Retrieved by SQL connectors → Applied by algorithms
```

**Critical Tables**:
- `A_REC`: Formation recruitment parameters (quotas stored here)
- `C_GRP`: Classification groups
- `A_REC_GRP_INT`: Internat groups with capacities
- `C_CAN_GRP`: Candidate rankings in groups

**Quota Storage** (ConnecteurDonneesAppelSQL.java:91-97):
- Scholarship rate: `A_RC_TAU_BRS_REC` column
- Geographic rate: `A_RC_TAU_NON_RES_REC` column (max non-residents)
- Flags indicate if quotas apply: `A_RC_FLG_TAU_BRS`, `A_RC_FLG_TAU_NON_RES`

### 4. Testing and Examples

**Example Quota Values** (for testing only):
- ExempleA1: 20% scholarship, 0% geographic (ExempleA1.java:37)
- ExempleA6: 10% scholarship, 95% local (ExempleA6.java:37)
- DemoOrdreAppelBdd: 25% scholarship (DemoOrdreAppelBdd.java:197)
- Random tests: 0-50% (ExempleAleatoire.java:47)

**Note**: Production values are NOT in the code - they're loaded from the production database at runtime.