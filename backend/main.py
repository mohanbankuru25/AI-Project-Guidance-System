
import os
import re
import hashlib
import secrets
from datetime import datetime
from typing import Generator

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sqlalchemy import (
    JSON,
    Column,
    DateTime,
    Integer,
    String,
    Text,
    create_engine,
    text,
)
from sqlalchemy.engine import URL
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import declarative_base, sessionmaker, Session

from services.blueprint_service import generate_project_blueprint


# -------------------- ENVIRONMENT --------------------

load_dotenv()

database_url = URL.create(
    drivername="mysql+pymysql",
    username=os.getenv("DB_USER", "root"),
    password=os.getenv("DB_PASSWORD", ""),
    host=os.getenv("DB_HOST", "localhost"),
    port=int(os.getenv("DB_PORT", "3306")),
    database=os.getenv("DB_NAME", "projectmentor"),
)

engine = create_engine(database_url, pool_pre_ping=True)

SessionLocal = sessionmaker(
    autocommit=False,
    autoflush=False,
    bind=engine,
)

Base = declarative_base()


# -------------------- FASTAPI APPLICATION --------------------

app = FastAPI(
    title="ProjectMentor AI API",
    description="Backend for the AI Academic Project Mentor",
    version="2.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# -------------------- DATABASE MODELS --------------------

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    full_name = Column(String(100), nullable=False)
    email = Column(String(255), nullable=False, unique=True, index=True)
    password_hash = Column(String(255), nullable=False)
    role = Column(String(20), nullable=False, default="student")
    created_at = Column(DateTime, default=datetime.utcnow)


class Project(Base):
    __tablename__ = "projects"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    title = Column(String(255), nullable=False)
    idea = Column(Text, nullable=False)
    problem = Column(Text, nullable=False)
    category = Column(String(100))
    technology = Column(String(100))
    difficulty = Column(String(50))
    duration = Column(String(50))
    skills = Column(Text)
    blueprint = Column(JSON)
    created_at = Column(DateTime, default=datetime.utcnow)


# Create missing tables without deleting existing records.
Base.metadata.create_all(bind=engine)


# -------------------- REQUEST MODELS --------------------

class RegisterRequest(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=100)
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=8, max_length=128)
    role: str = "student"


class LoginRequest(BaseModel):
    email: str
    password: str


class ProjectRequest(BaseModel):
    title: str = Field(..., min_length=1)
    idea: str = Field(..., min_length=1)
    problem: str = Field(..., min_length=1)
    category: str = "Artificial Intelligence"
    technology: str = "Python"
    difficulty: str = "Intermediate"
    duration: str = "8 weeks"
    skills: str = ""


# -------------------- PASSWORD HELPERS --------------------

def hash_password(password: str) -> str:
    salt = secrets.token_bytes(16)

    password_hash = hashlib.scrypt(
        password.encode("utf-8"),
        salt=salt,
        n=16384,
        r=8,
        p=1,
        dklen=64,
    )

    return f"scrypt${salt.hex()}${password_hash.hex()}"


def verify_password(password: str, stored_hash: str) -> bool:
    try:
        algorithm, salt_hex, hash_hex = stored_hash.split("$")

        if algorithm != "scrypt":
            return False

        salt = bytes.fromhex(salt_hex)
        expected_hash = bytes.fromhex(hash_hex)

        actual_hash = hashlib.scrypt(
            password.encode("utf-8"),
            salt=salt,
            n=16384,
            r=8,
            p=1,
            dklen=len(expected_hash),
        )

        return secrets.compare_digest(actual_hash, expected_hash)

    except (ValueError, TypeError):
        return False


# -------------------- DATABASE SESSION --------------------

def get_db() -> Generator[Session, None, None]:
    db = SessionLocal()

    try:
        yield db
    finally:
        db.close()


# -------------------- BASIC ENDPOINTS --------------------

@app.get("/")
def home():
    return {"message": "ProjectMentor AI backend is running!"}


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/health/database")
def database_health(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
        return {"database": "connected"}
    except Exception as exc:
        raise HTTPException(
            status_code=503,
            detail="Database connection failed. Check your .env settings.",
        ) from exc


# -------------------- REGISTRATION ENDPOINT --------------------

@app.post("/api/auth/register", status_code=201)
def register_user(
    user_data: RegisterRequest,
    db: Session = Depends(get_db),
):
    full_name = user_data.full_name.strip()
    email = user_data.email.strip().lower()
    role = user_data.role.strip().lower()

    if len(full_name) < 2:
        raise HTTPException(
            status_code=422,
            detail="Please enter your full name.",
        )

    if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email):
        raise HTTPException(
            status_code=422,
            detail="Please enter a valid email address.",
        )

    # Map the frontend role "teacher" to "faculty".
    if role == "teacher":
        role = "faculty"

    if role not in ("student", "faculty"):
        raise HTTPException(
            status_code=422,
            detail="Role must be student or faculty.",
        )

    existing_user = db.query(User).filter(User.email == email).first()

    if existing_user:
        raise HTTPException(
            status_code=409,
            detail="This email is already registered.",
        )

    new_user = User(
        full_name=full_name,
        email=email,
        password_hash=hash_password(user_data.password),
        role=role,
    )

    try:
        db.add(new_user)
        db.commit()
        db.refresh(new_user)

    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="This email is already registered.",
        ) from exc

    except Exception as exc:
        db.rollback()
        print(f"Registration failed: {type(exc).__name__}: {exc}")
        raise HTTPException(
            status_code=500,
            detail="Registration failed. Check the database configuration.",
        ) from exc

    return {
        "message": "Registration successful!",
        "user": {
            "id": new_user.id,
            "full_name": new_user.full_name,
            "email": new_user.email,
            "role": new_user.role,
        },
    }


# -------------------- LOGIN ENDPOINT --------------------

@app.post("/api/auth/login")
def login_user(
    login_data: LoginRequest,
    db: Session = Depends(get_db),
):
    email = login_data.email.strip().lower()

    user = db.query(User).filter(User.email == email).first()

    if user is None or not verify_password(
        login_data.password,
        user.password_hash,
    ):
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password.",
        )

    return {
        "message": "Login successful!",
        "user": {
            "id": user.id,
            "full_name": user.full_name,
            "email": user.email,
            "role": user.role,
        },
    }


# -------------------- PROJECT BLUEPRINT ENDPOINT --------------------

@app.post("/api/projects/blueprint")
def generate_blueprint(
    project: ProjectRequest,
    db: Session = Depends(get_db),
):
    project_data = project.model_dump()

    # Run the local rule-based agents; no external AI API is required.
    try:
        blueprint = generate_project_blueprint(project_data)

    except Exception as exc:
        print(f"Blueprint generation failed: {type(exc).__name__}: {exc}")
        raise HTTPException(
            status_code=500,
            detail="Blueprint generation failed. Check the backend terminal and agent files.",
        ) from exc

    # Save the project and its generated blueprint to MySQL.
    new_project = Project(
        title=project.title,
        idea=project.idea,
        problem=project.problem,
        category=project.category,
        technology=project.technology,
        difficulty=project.difficulty,
        duration=project.duration,
        skills=project.skills,
        blueprint=blueprint,
    )

    try:
        db.add(new_project)
        db.commit()
        db.refresh(new_project)

    except Exception as exc:
        db.rollback()
        print(f"Project database save failed: {type(exc).__name__}: {exc}")
        raise HTTPException(
            status_code=500,
            detail="Could not save the generated blueprint to MySQL.",
        ) from exc

    return {
        "id": new_project.id,
        "title": new_project.title,
        "blueprint": blueprint,
        "created_at": (
            new_project.created_at.isoformat()
            if new_project.created_at
            else None
        ),
    }


# -------------------- GET ALL PROJECTS --------------------

@app.get("/api/projects")
def get_projects(db: Session = Depends(get_db)):
    projects = db.query(Project).order_by(Project.id.desc()).all()

    return [
        {
            "id": project.id,
            "title": project.title,
            "idea": project.idea,
            "problem": project.problem,
            "category": project.category,
            "technology": project.technology,
            "difficulty": project.difficulty,
            "duration": project.duration,
            "skills": project.skills,
            "blueprint": project.blueprint,
            "created_at": (
                project.created_at.isoformat()
                if project.created_at
                else None
            ),
        }
        for project in projects
    ]


# -------------------- GET ONE PROJECT --------------------

@app.get("/api/projects/{project_id}")
def get_project(
    project_id: int,
    db: Session = Depends(get_db),
):
    project = db.query(Project).filter(
        Project.id == project_id
    ).first()

    if project is None:
        raise HTTPException(
            status_code=404,
            detail="Project not found.",
        )

    return {
        "id": project.id,
        "title": project.title,
        "idea": project.idea,
        "problem": project.problem,
        "category": project.category,
        "technology": project.technology,
        "difficulty": project.difficulty,
        "duration": project.duration,
        "skills": project.skills,
        "blueprint": project.blueprint,
        "created_at": (
            project.created_at.isoformat()
            if project.created_at
            else None
        ),
    }
