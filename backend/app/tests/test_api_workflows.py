from app.core.config import Settings
from app.services.gemini_service import GeminiConfigurationError, GeminiService
from app.tests.conftest import make_jwt


def test_health_and_jwt_validation_hardening(test_env):
    client, _, _ = test_env
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json()["status"] == "ok"

    # Missing token -> 401
    assert client.get("/api/auth/me").status_code == 401

    # Malformed token -> 401
    assert client.get("/api/auth/me", headers={"Authorization": "Bearer bad-jwt"}).status_code == 401

    # Expired token -> 401
    expired = make_jwt("stu-1", "s@college.edu", exp_offset_seconds=-10)
    assert client.get("/api/auth/me", headers={"Authorization": f"Bearer {expired}"}).status_code == 401

    # Wrong issuer -> 401
    wrong_iss = make_jwt("stu-1", "s@college.edu", issuer="https://evil.example.com/auth/v1")
    assert client.get("/api/auth/me", headers={"Authorization": f"Bearer {wrong_iss}"}).status_code == 401

    # Wrong audience -> 401
    wrong_aud = make_jwt("stu-1", "s@college.edu", audience="anon")
    assert client.get("/api/auth/me", headers={"Authorization": f"Bearer {wrong_aud}"}).status_code == 401


def test_role_escalation_prevention_and_admin_governance(test_env):
    client, db, _ = test_env

    # Attempt to spoof role='admin' or 'faculty' via user_metadata in JWT -> MUST stay 'student'
    spoofed_token = make_jwt("stu-spoof", "spoof@college.edu", meta_role="admin", full_name="Spoofer")
    me = client.get("/api/auth/me", headers={"Authorization": f"Bearer {spoofed_token}"})
    assert me.status_code == 200
    assert me.json()["role"] == "student"

    # Student cannot access faculty or admin routes
    assert client.get("/api/faculty/dashboard", headers={"Authorization": f"Bearer {spoofed_token}"}).status_code == 403
    assert client.get("/api/admin/overview", headers={"Authorization": f"Bearer {spoofed_token}"}).status_code == 403
    assert client.post(
        "/api/admin/assignments",
        headers={"Authorization": f"Bearer {spoofed_token}"},
        json={"faculty_id": "fac-1", "project_id": "proj-1"},
    ).status_code == 403

    # Seed an authorized admin and faculty in DB
    db.ensure_profile(user_id="adm-1", email="admin@college.edu", full_name="System Admin")
    db.update_user_role("adm-1", "admin")
    db.ensure_profile(user_id="fac-1", email="fac@college.edu", full_name="Prof. Rao")
    db.update_user_role("fac-1", "faculty")

    admin_token = make_jwt("adm-1", "admin@college.edu", full_name="System Admin")
    faculty_token = make_jwt("fac-1", "fac@college.edu", full_name="Prof. Rao")
    admin_headers = {"Authorization": f"Bearer {admin_token}"}
    faculty_headers = {"Authorization": f"Bearer {faculty_token}"}

    # Faculty cannot access admin routes or student-only routes
    assert client.get("/api/admin/overview", headers=faculty_headers).status_code == 403
    assert client.patch("/api/admin/users/stu-spoof/role", headers=faculty_headers, json={"role": "faculty"}).status_code == 403
    assert client.get("/api/assessments/questions", headers=faculty_headers).status_code == 403

    # Admin can view overview and promote student -> faculty, and cannot downgrade themselves
    assert client.get("/api/admin/overview", headers=admin_headers).status_code == 200
    promo = client.patch("/api/admin/users/stu-spoof/role", headers=admin_headers, json={"role": "faculty"})
    assert promo.status_code == 200
    assert promo.json()["user"]["role"] == "faculty"
    self_down = client.patch("/api/admin/users/adm-1/role", headers=admin_headers, json={"role": "student"})
    assert self_down.status_code == 400


def test_gemini_missing_key_raises_clear_configuration_error():
    service = GeminiService(Settings(gemini_api_key=""))
    try:
        service._get_client()
        assert False, "Expected GeminiConfigurationError"
    except GeminiConfigurationError as exc:
        assert "GEMINI_API_KEY" in str(exc)


def test_end_to_end_m1_to_m4_workflow_and_security(test_env):
    client, db, _ = test_env

    # Seed admin & faculty via authoritative DB records (not JWT metadata)
    db.ensure_profile(user_id="adm-1", email="admin@college.edu", full_name="Admin")
    db.update_user_role("adm-1", "admin")
    db.ensure_profile(user_id="fac-1", email="prof@college.edu", full_name="Dr. Rao")
    db.update_user_role("fac-1", "faculty")

    student_a_token = make_jwt("stu-a", "a@college.edu", full_name="Aarav Student")
    student_b_token = make_jwt("stu-b", "b@college.edu", full_name="Bina Student")
    faculty_token = make_jwt("fac-1", "prof@college.edu", full_name="Dr. Rao")
    admin_token = make_jwt("adm-1", "admin@college.edu", full_name="Admin")

    headers_a = {"Authorization": f"Bearer {student_a_token}"}
    headers_b = {"Authorization": f"Bearer {student_b_token}"}
    headers_fac = {"Authorization": f"Bearer {faculty_token}"}
    headers_adm = {"Authorization": f"Bearer {admin_token}"}

    # M1: Profile completion calculated dynamically (incomplete when skills missing)
    partial_prof = client.put(
        "/api/profiles/me",
        headers=headers_a,
        json={
            "full_name": "Aarav Student",
            "college_name": "NIT Engineering",
            "department": "Computer Science",
            "degree": "B.Tech",
            "year_of_study": "Final Year",
            "technical_skills": [],
            "programming_languages": [],
            "areas_of_interest": [],
        },
    )
    assert partial_prof.status_code == 200
    assert partial_prof.json()["profile_completed"] is False

    # Complete profile with skills -> profile_completed becomes True
    full_prof = client.put(
        "/api/profiles/me",
        headers=headers_a,
        json={
            "full_name": "Aarav Student",
            "college_name": "NIT Engineering",
            "department": "Computer Science",
            "degree": "B.Tech",
            "year_of_study": "Final Year",
            "previous_project_experience": "Built a REST notes app",
            "preferred_project_domain": "Artificial Intelligence",
            "bio": "Interested in applied AI.",
            "technical_skills": ["REST APIs", "SQL"],
            "programming_languages": ["Python", "TypeScript"],
            "areas_of_interest": ["AI", "Web Development"],
            "tools_and_frameworks": ["React", "FastAPI"],
            "experience_level": "intermediate",
        },
    )
    assert full_prof.status_code == 200
    assert full_prof.json()["profile_completed"] is True

    # M1: Skill Assessment
    assess_res = client.post(
        "/api/assessments",
        headers=headers_a,
        json={
            "weekly_available_hours": 14,
            "preferred_learning_style": "hands-on",
            "answers": [
                {
                    "question_id": "tech_architecture",
                    "category": "technical_knowledge",
                    "question": "Explain REST + JWT",
                    "answer": "Frontend sends Bearer JWT in Authorization header to FastAPI.",
                    "self_rating": 4,
                },
                {
                    "question_id": "prog_problem_solving",
                    "category": "programming_skills",
                    "question": "Strongest language",
                    "answer": "Python and TypeScript with modular tests.",
                    "self_rating": 4,
                },
                {
                    "question_id": "subject_domain",
                    "category": "subject_knowledge",
                    "question": "Domain concepts",
                    "answer": "Relational schemas, RLS policies, and API validation.",
                    "self_rating": 3,
                },
            ],
        },
    )
    assert assess_res.status_code == 201
    assert assess_res.json()["assessment"]["overall_score"] == 75.4

    # M1 + M2: Project Submission & AI Blueprint Workflow
    proj_res = client.post(
        "/api/projects",
        headers=headers_a,
        json={
            "title": "Smart Study Assistant",
            "description": "An AI-guided academic planning and study tracker for engineering students.",
            "domain": "Artificial Intelligence",
            "preferred_technologies": ["React", "FastAPI", "Supabase"],
            "duration_weeks": 8,
            "expected_outcomes": "Working web platform with personalized study plans and progress analytics.",
            "trigger_ai_workflow": True,
        },
    )
    assert proj_res.status_code == 201
    bundle = proj_res.json()
    project_id = bundle["project"]["id"]
    assert bundle["blueprint"]["feasibility_score"] == 84.0
    assert bundle["blueprint"]["generation_status"] == "completed"
    assert len(bundle["milestones"]) == 2

    # Security: Student B cannot read Student A's project or chat with Student A's mentor
    assert client.get(f"/api/projects/{project_id}", headers=headers_b).status_code == 403
    assert (
        client.post(
            "/api/mentor/chat",
            headers=headers_b,
            json={"project_id": project_id, "message": "Leak project details"},
        ).status_code
        == 403
    )

    # M3: Student A completes a task -> real progress updates (1 of 4 tasks = 25%)
    first_task_id = bundle["milestones"][0]["tasks"][0]["id"]
    task_res = client.patch(
        f"/api/projects/{project_id}/tasks/{first_task_id}",
        headers=headers_a,
        json={"is_completed": True},
    )
    assert task_res.status_code == 200
    assert task_res.json()["progress"]["completed_tasks"] == 1
    assert task_res.json()["progress"]["progress_percentage"] == 25.0

    # M2 Regression: Regenerating blueprint MUST preserve completed tasks and avoid duplicate milestones!
    regen_res = client.post(
        f"/api/projects/{project_id}/blueprint/generate",
        headers=headers_a,
    )
    assert regen_res.status_code == 200
    regen_bundle = regen_res.json()
    assert len(regen_bundle["milestones"]) == 2
    assert regen_bundle["progress"]["completed_tasks"] == 1
    assert regen_bundle["progress"]["progress_percentage"] == 25.0

    # M3: Multiple milestones per project week are supported
    extra_ms = client.post(
        f"/api/projects/{project_id}/milestones",
        headers=headers_a,
        json={
            "week_number": 1,
            "title": "Week 1 Extra Setup",
            "completion_criteria": "Environment variables configured",
        },
    )
    assert extra_ms.status_code == 201

    # M3: AI Mentor chat + strict conversation ownership isolation
    chat_res = client.post(
        "/api/mentor/chat",
        headers=headers_a,
        json={"project_id": project_id, "message": "How should I verify Supabase JWTs?"},
    )
    assert chat_res.status_code == 200
    assert "Week 1" in chat_res.json()["mentor_message"]["content"]
    conv_id = chat_res.json()["conversation"]["id"]

    # Student B and Faculty cannot read Student A's private mentor messages by conversation_id
    assert client.get(f"/api/mentor/messages/{conv_id}", headers=headers_b).status_code == 403
    assert client.get(f"/api/mentor/messages/{conv_id}", headers=headers_fac).status_code == 403

    # M3: Weekly check-in + duplicate week prevention + Plan adjustment approval
    chk_res = client.post(
        f"/api/projects/{project_id}/checkins",
        headers=headers_a,
        json={
            "week_number": 1,
            "tasks_completed": "Configured Supabase tables",
            "current_progress": "25% done",
            "challenges_faced": "Delayed on RLS testing",
            "tasks_pending": "Login UI and API routes",
            "help_required": "Schedule adjustment",
            "is_delayed": True,
        },
    )
    assert chk_res.status_code == 201
    checkin = chk_res.json()["checkin"]
    assert checkin["adjustment_status"] == "pending_approval"

    # Submitting a second check-in for Week 1 on the same project -> 409 Conflict
    dup_chk = client.post(
        f"/api/projects/{project_id}/checkins",
        headers=headers_a,
        json={
            "week_number": 1,
            "tasks_completed": "Duplicate",
            "current_progress": "25% done",
            "tasks_pending": "None",
        },
    )
    assert dup_chk.status_code == 409

    adj_res = client.post(
        f"/api/projects/{project_id}/checkins/{checkin['id']}/adjustment",
        headers=headers_a,
        json={"decision": "approved", "student_note": "Agreed to shift Week 2 to Week 3"},
    )
    assert adj_res.status_code == 200
    assert adj_res.json()["checkin"]["adjustment_status"] == "approved"

    # M3: Document generation + PDF and DOCX download
    doc_res = client.post(
        f"/api/projects/{project_id}/documents/generate",
        headers=headers_a,
        json={"document_type": "synopsis"},
    )
    assert doc_res.status_code == 201
    doc_id = doc_res.json()["document"]["id"]
    pdf_res = client.get(f"/api/projects/{project_id}/documents/{doc_id}/download?format=pdf", headers=headers_a)
    assert pdf_res.status_code == 200 and pdf_res.content[:4] == b"%PDF"
    docx_res = client.get(f"/api/projects/{project_id}/documents/{doc_id}/download?format=docx", headers=headers_a)
    assert docx_res.status_code == 200 and docx_res.content[:2] == b"PK"

    # M4: Faculty cannot view unassigned project and cannot self-assign
    assert client.get(f"/api/faculty/projects/{project_id}", headers=headers_fac).status_code == 403
    assert client.post("/api/admin/assignments", headers=headers_fac, json={"faculty_id": "fac-1", "project_id": project_id}).status_code == 403

    # Admin assigns faculty to project; duplicate assignment rejected with 409
    assign_res = client.post(
        "/api/admin/assignments",
        headers=headers_adm,
        json={"faculty_id": "fac-1", "project_id": project_id},
    )
    assert assign_res.status_code == 201
    dup_res = client.post(
        "/api/admin/assignments",
        headers=headers_adm,
        json={"faculty_id": "fac-1", "project_id": project_id},
    )
    assert dup_res.status_code == 409

    dash_res = client.get("/api/faculty/dashboard", headers=headers_fac)
    assert dash_res.status_code == 200
    assert dash_res.json()["summary"]["total_assigned_students"] == 1
    assert dash_res.json()["summary"]["total_active_projects"] == 1

    # Milestone belonging to wrong project rejected with 400
    bad_rev = client.post(
        f"/api/faculty/projects/{project_id}/reviews",
        headers=headers_fac,
        json={
            "milestone_id": "non-existent-ms-id",
            "review_type": "approval",
            "decision": "approved",
            "comment": "Should fail milestone ownership check.",
        },
    )
    assert bad_rev.status_code == 400

    # Valid Faculty review & approval + AI project health summary with ai_model stored
    rev_res = client.post(
        f"/api/faculty/projects/{project_id}/reviews",
        headers=headers_fac,
        json={
            "review_type": "approval",
            "decision": "approved",
            "comment": "Scope and revised timeline look solid.",
        },
    )
    assert rev_res.status_code == 201
    assert rev_res.json()["project"]["plan_approval_status"] == "approved"

    health_res = client.post(
        f"/api/faculty/projects/{project_id}/health-summary",
        headers=headers_fac,
    )
    assert health_res.status_code == 200
    assert health_res.json()["health_summary"]["progress_percentage"] == 25.0
    assert health_res.json()["review"]["ai_model"] == "gemini-3.5-flash"

    # Admin can inspect and remove assignment; once removed, faculty loses access (403)
    overview = client.get("/api/admin/overview", headers=headers_adm)
    assert overview.status_code == 200
    assign_id = overview.json()["assignments"][0]["id"]
    del_assign = client.delete(f"/api/admin/assignments/{assign_id}", headers=headers_adm)
    assert del_assign.status_code == 200
    assert client.get(f"/api/faculty/projects/{project_id}", headers=headers_fac).status_code == 403
