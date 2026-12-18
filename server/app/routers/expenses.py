"""Expense CRUD: list (paged, searchable), create, update, delete."""

import uuid
from datetime import date

from fastapi import APIRouter, Depends, Query, Response, status
from sqlalchemy.orm import Session

from app import messages
from app.auth import get_current_uid
from app.db import get_db
from app.errors import AppError
from app.schemas.expense import CATEGORY_VALUES, ExpenseCreate, ExpenseList, ExpenseOut, ExpenseUpdate
from app.services import expense_service

router = APIRouter(prefix="/expenses", tags=["expenses"])


@router.get("", response_model=ExpenseList)
def list_expenses(
    limit: int = Query(30, ge=1, le=100),
    offset: int = Query(0, ge=0),
    q: str | None = Query(None, max_length=100),
    category: str | None = None,
    start: date | None = None,
    end: date | None = None,
    uid: str = Depends(get_current_uid),
    db: Session = Depends(get_db),
) -> ExpenseList:
    """The Transactions list: 30 at a time, newest first, with search and filters."""
    if category is not None and category not in CATEGORY_VALUES:
        raise AppError(422, "validation_error", messages.CATEGORY, "category")
    return expense_service.list_expenses(
        db, uid, limit=limit, offset=offset, q=q, category=category, start=start, end=end
    )


@router.post("", response_model=ExpenseOut, status_code=status.HTTP_201_CREATED)
def create_expense(
    body: ExpenseCreate,
    allow_duplicate: bool = False,
    uid: str = Depends(get_current_uid),
    db: Session = Depends(get_db),
) -> ExpenseOut:
    """Save from the Confirm screen. 409 if it looks like a double add."""
    expense = expense_service.create_expense(db, uid, body, allow_duplicate=allow_duplicate)
    return ExpenseOut.model_validate(expense)


@router.patch("/{expense_id}", response_model=ExpenseOut)
def update_expense(
    expense_id: uuid.UUID,
    body: ExpenseUpdate,
    uid: str = Depends(get_current_uid),
    db: Session = Depends(get_db),
) -> ExpenseOut:
    """Edit from the Confirm screen; only the fields sent are changed."""
    changes = body.model_dump(exclude_unset=True)
    expense = expense_service.update_expense(db, uid, expense_id, changes)
    return ExpenseOut.model_validate(expense)


@router.delete("/{expense_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_expense(
    expense_id: uuid.UUID,
    uid: str = Depends(get_current_uid),
    db: Session = Depends(get_db),
) -> Response:
    """Delete after the app's 4-second Undo window has passed."""
    expense_service.delete_expense(db, uid, expense_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
