from datetime import UTC, datetime

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.dependencies import CurrentPrincipal, get_current_principal
from app.core.security import hash_password, hash_session_token, issue_session_token, verify_password
from app.db.session import get_db
from app.models.hotel import Hotel
from app.models.security import Permission, Role, RolePermission, Session as DbSession, User, UserHotel, UserRole
from app.schemas.auth import AuthUserRead, BootstrapRequest, LoginRequest, LoginResponse, MessageResponse


router = APIRouter(prefix="/auth", tags=["auth"])
logout_scheme = HTTPBearer()
DEFAULT_PERMISSIONS = (
    "rooms.manage",
    "clients.write",
    "reservations.write",
    "stays.check_in",
    "stays.check_out",
    "settings.write",
    "invoices.write",
    "payments.write",
    "invoices.close",
    "products.manage",
    "consumptions.write",
    "consumptions.cancel",
)


def _roles(db: Session, user_id, hotel_id) -> list[str]:
    rows = db.scalars(
        select(Role.code)
        .join(UserRole, UserRole.role_id == Role.id)
        .where(UserRole.user_id == user_id, UserRole.hotel_id == hotel_id)
    )
    return list(rows)


def _user_read(db: Session, user: User, hotel_id) -> AuthUserRead:
    return AuthUserRead(
        id=user.id,
        username=user.username,
        display_name=user.display_name,
        hotel_id=hotel_id,
        roles=_roles(db, user.id, hotel_id),
    )


@router.post("/login", response_model=LoginResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> LoginResponse:
    user = db.scalar(select(User).where(User.username == payload.username.strip().lower()))
    if user is None or not user.is_active or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Identifiant ou mot de passe incorrect.")
    if user.locked_until is not None and user.locked_until > datetime.now(UTC):
        raise HTTPException(status_code=status.HTTP_423_LOCKED, detail="Compte temporairement bloqué.")

    hotel_query = select(UserHotel).where(UserHotel.user_id == user.id, UserHotel.is_active.is_(True))
    if payload.hotel_id is not None:
        hotel_query = hotel_query.where(UserHotel.hotel_id == payload.hotel_id)
    else:
        hotel_query = hotel_query.order_by(UserHotel.is_default.desc())
    membership = db.scalars(hotel_query).first()
    if membership is None:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Aucun établissement autorisé.")

    token, token_hash, expires_at = issue_session_token()
    db.add(
        DbSession(
            user_id=user.id,
            hotel_id=membership.hotel_id,
            token_hash=token_hash,
            expires_at=expires_at,
        )
    )
    user.last_login_at = datetime.now(UTC)
    user.failed_login_count = 0
    db.commit()
    return LoginResponse(
        access_token=token,
        expires_at=expires_at,
        user=_user_read(db, user, membership.hotel_id),
    )


@router.post("/bootstrap", response_model=MessageResponse, status_code=status.HTTP_201_CREATED)
def bootstrap(payload: BootstrapRequest, db: Session = Depends(get_db)) -> MessageResponse:
    """Créer le premier administrateur d'un hôtel nouvellement provisionné.

    Cette route ne fonctionne qu'une seule fois par établissement. En production,
    elle devra être protégée par un secret d'installation ou désactivée après le
    provisioning initial.
    """
    hotel = db.get(Hotel, payload.hotel_id)
    if hotel is None or not hotel.is_active:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Établissement introuvable.")
    if db.scalar(select(UserHotel).where(UserHotel.hotel_id == payload.hotel_id)) is not None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="L'établissement possède déjà un utilisateur.")
    username = payload.username.strip().lower()
    if db.scalar(select(User).where(User.username == username)) is not None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Cet identifiant existe déjà.")
    user = User(
        username=username,
        display_name=payload.display_name.strip(),
        password_hash=hash_password(payload.password),
        must_change_password=False,
    )
    role = Role(hotel_id=payload.hotel_id, code="administrator", name="Administrateur", is_system=True)
    db.add_all([user, role])
    db.flush()
    db.add(UserHotel(user_id=user.id, hotel_id=payload.hotel_id, is_default=True))
    db.add(UserRole(user_id=user.id, hotel_id=payload.hotel_id, role_id=role.id))
    for code in DEFAULT_PERMISSIONS:
        permission = db.scalar(select(Permission).where(Permission.code == code))
        if permission is None:
            permission = Permission(code=code, description=f"Permission {code}")
            db.add(permission)
            db.flush()
        db.add(RolePermission(role_id=role.id, permission_id=permission.id))
    db.commit()
    return MessageResponse(message="Administrateur initial créé.")


@router.get("/me", response_model=AuthUserRead)
def me(
    principal: CurrentPrincipal = Depends(get_current_principal),
    db: Session = Depends(get_db),
) -> AuthUserRead:
    user = db.get(User, principal.user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Utilisateur introuvable.")
    return _user_read(db, user, principal.hotel_id)


@router.post("/logout", response_model=MessageResponse)
def logout(
    credentials: HTTPAuthorizationCredentials = Depends(logout_scheme),
    db: Session = Depends(get_db),
) -> MessageResponse:
    token_hash = hash_session_token(credentials.credentials)
    session = db.scalar(select(DbSession).where(DbSession.token_hash == token_hash))
    if session is not None:
        session.revoked_at = datetime.now(UTC)
        db.commit()
    return MessageResponse(message="Session fermée.")
