# Virtual Fitness Coach

An AI-based personal trainer Stacks smart contract project built with Clarinet. The system models on-chain workout plans and performance analytics. Two Clarity contracts keep the logic simple, auditable, and focused on core features.

## Overview

- workout-planner: Design, publish, and enroll in personalized workout programs.
- performance-analyzer: Record workout session results, compute aggregates, and surface insights.

No cross-contract calls are used. Each module is standalone and deployable independently.

## Features

- Create workout programs with phases, difficulty, goals, and metadata
- Enroll in programs and track completion per session
- Submit workout metrics (reps, sets, time, RPE, notes)
- Aggregate personal stats and compute simple trends
- Read-only queries for programs, enrollments, and analytics

## Project Structure

- Clarinet.toml: Clarinet configuration
- contracts/: Clarity source (added on development)
- tests/: Test scaffolding
- settings/: Network configs (Devnet/Testnet/Mainnet)
- package.json: Tooling

## Branching Strategy

- main: Initialization files and README only
- development: Contracts, docs, and active work

## Development

Prerequisites:
- Node.js and npm
- Clarinet (https://docs.hiro.so/clarinet)
- GitHub CLI (gh)

Install deps:
- npm install

Check contracts:
- clarinet check

## Contracts

- workout-planner.clar: Programs and sessions enrollment.
- performance-analyzer.clar: Session results and analytics.

License: MIT
