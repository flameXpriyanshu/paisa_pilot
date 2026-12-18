# Learnings

Each day: run the code, read it, and write 3 lines here in your own words on
what it does and why. This file becomes your interview notes. The questions
come from the UX doc's "Understand" checks; the file pointers show where to
look.

## Day 1: server skeleton

- What is a FastAPI dependency? (`server/app/auth.py`, `server/app/db.py`)
- Why does the user id come from the token, never from the request body?

My notes:

## Day 2: expenses API

- Why store paise and not rupees? This project stores rupees, but as an exact
  `NUMERIC(10,2)` and Python `Decimal`, never a float. Explain why both
  integer paise and exact decimals avoid rounding bugs, why a float doesn't,
  and why the app may use a `double` only for showing amounts.
  (`server/migrations/001_init.sql`, `server/app/money.py`, `lib/core/utils/money.dart`)
- How does pagination with `limit` and `offset` work? Why fetch `limit + 1`
  rows? (`server/app/services/expense_service.py`)

My notes:

## Day 3: extraction

- What is structured output, and why validate it anyway? (`server/app/llm/client.py`, `server/app/services/extraction.py`)
- Why mask long digit runs before calling the LLM?

My notes:

## Day 4: deploy

- What does the Dockerfile do, line by line? Why do secrets go in Secret
  Manager and not in the image? (`server/Dockerfile`, `server/deploy.md`)

My notes:

## Day 5: Flutter skeleton and auth

- How do `BlocProvider`, `BlocBuilder` and `BlocListener` differ?
- Why do states extend `Equatable`?
- How does go_router's `redirect` keep signed-out users away from Home?
  (`lib/core/router/app_router.dart`)
- What does the Dio interceptor do on a 401? (`lib/core/network/auth_interceptor.dart`)

My notes:

## Day 6: Home

- Why does HomeCubit listen to `ExpenseRepository.changes`?

My notes:

## Day 8: Add and Confirm

- Why does a single state class with `copyWith` suit a form better than many
  state classes? (`lib/features/expenses/presentation/add/add_expense_state.dart`)

My notes:

## Day 9: receipts and Transactions

- Why does OCR run on the phone and not on the server?
- How do debounce and "delete after the snackbar closes" work?
  (`lib/features/expenses/presentation/transactions/transactions_cubit.dart`)

My notes:

## Day 10: agent server (most important for interviews)

- Draw the agent loop on a whiteboard. (`server/app/services/agent.py`)
- Why does the LLM never write SQL? (`server/app/services/agent_tools.py`)
- What stops it from reading another user's data?

My notes:

## Day 11: ChatBloc

- Why is the chat a Bloc while the other screens are Cubits?
- What would `transformer: droppable()` do here?
  (`lib/features/chat/presentation/bloc/chat_bloc.dart`)

My notes:

## Day 12: tests and CI

- What does `blocTest` check that a plain unit test doesn't?

My notes:
