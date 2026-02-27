# AaaS Product - Stealth MVP V2

B2B assessment platform for academic institutes with RAG-based MCQ generation.

## Project Structure

```
aaas-platform/
├── apps/
│   ├── frontend/              # Next.js application
│   └── backend/               # Express API server
├── packages/
│   ├── shared-types/          # Shared TypeScript types
│   ├── db-client/             # Database client & migrations
│   └── rag-engine/            # RAG processing
└── scripts/                   # Utility scripts
```

## Technology Stack

- **Frontend**: Next.js 14 (React) with TypeScript
- **Backend**: Node.js + Express with TypeScript
- **Database**: PostgreSQL + pgvector
- **RAG**: OpenAI embeddings + Anthropic Claude

## Getting Started

### Prerequisites

- Node.js >= 18
- PostgreSQL >= 14 with pgvector extension
- npm >= 9

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   npm install
   ```

3. Set up environment variables:
   ```bash
   cp .env.example .env
   # Edit .env with your actual values
   ```

4. Start development servers:
   ```bash
   npm run dev
   ```

- Frontend: http://localhost:3000
- Backend: http://localhost:4000

## Development

- `npm run dev` - Start all dev servers
- `npm run build` - Build all packages
- `npm run lint` - Lint all packages
- `npm run format` - Format code with Prettier

## Documentation

See `docs/` directory for detailed documentation:
- Architecture decisions
- API documentation
- Database schema

## License

Proprietary - All rights reserved
