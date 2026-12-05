# Avira Payment Server (FastAPI)

Local backend to securely handle TrustAp Escrow payments for the Avira Aviations pilot app.

## Prerequisites

- Python 3.8+
- [TrustAp Staging API Key](https://docs.trustap.com/docs/intro/auth)
- Supabase Service Role Key

## Setup

1. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

2. **Configure environment:**
   Create a `.env` file in this directory (see `.env.example`):
   ```env
   TRUSTAP_API_KEY=your_trustap_staging_api_key
   SUPABASE_URL=your_supabase_url
   SUPABASE_SERVICE_ROLE_KEY=your_supabase_service_role_key
   PORT=3000
   ```

3. **Run the server:**
   ```bash
   python main.py
   ```
   The server will run at `http://localhost:3000`.

## Endpoints

- `POST /api/trustap/create-transaction`: Initiates a TrustAp escrow transaction.
- `POST /api/trustap/webhook`: Listener for TrustAp status updates (payment held, released, etc.).
