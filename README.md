
# ProjectMentor AI
### AI-Powered Academic Project Guidance and Mentorship Platform

<p align="center">
  <img src="https://img.shields.io/badge/Project-Academic%20AI%20Platform-blue?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Frontend-React%20%7C%20TypeScript-blue?style=for-the-badge&logo=react" />
  <img src="https://img.shields.io/badge/Backend-FastAPI-green?style=for-the-badge&logo=fastapi" />
  <img src="https://img.shields.io/badge/Database-Supabase-3ECF8E?style=for-the-badge&logo=supabase" />
  <img src="https://img.shields.io/badge/AI-Google%20Gemini-4285F4?style=for-the-badge&logo=google" />
</p>

---

## 📑 Table of Contents

1. [Project Overview](#1-project-overview)
2. [Problem Statement](#2-problem-statement)
3. [Project Objectives](#3-project-objectives)
4. [Proposed Solution](#4-proposed-solution)
5. [Scope of the Project](#5-scope-of-the-project)
6. [Key Features and Functionalities](#6-key-features-and-functionalities)
   - [Student Module](#61-student-module)
   - [AI Project Guidance Module](#62-ai-project-guidance-module)
   - [Faculty Module](#63-faculty-module)
   - [Administration Module](#64-administration-module)
7. [AI-Based Project Guidance Process](#7-ai-based-project-guidance-process)
8. [Project Development Lifecycle](#8-project-development-lifecycle)
9. [System Architecture](#9-system-architecture)
10. [Technology Stack](#10-technology-stack)
11. [System Modules and Responsibilities](#11-system-modules-and-responsibilities)
12. [Database and Data Management](#12-database-and-data-management)
13. [Security and Access Control](#13-security-and-access-control)
14. [Expected Project Outcomes](#14-expected-project-outcomes)
15. [Quality Assurance and Testing](#15-quality-assurance-and-testing)
16. [Project Limitations](#16-project-limitations)
17. [Future Enhancements](#17-future-enhancements)
18. [Conclusion](#18-conclusion)
19. [Project Information](#project-information)

---

## 1. Project Overview

**ProjectMentor AI** is an AI-powered academic project guidance and mentorship platform developed to support students throughout their academic project development lifecycle.

Academic project development involves several important stages, including identifying a suitable project idea, evaluating its feasibility, selecting appropriate technologies, defining project objectives, preparing an implementation plan, managing tasks, and monitoring progress.

Students may find it difficult to organize these activities independently, particularly when they have limited experience in project planning and implementation.

ProjectMentor AI addresses these challenges by integrating Artificial Intelligence with academic project management and faculty supervision.

The platform uses Google Gemini AI to support project evaluation, scope definition, technology recommendations, timeline generation, risk identification, and academic guidance.

It provides separate interfaces and role-based functionality for Students, Faculty Members, and Administrators.

The overall objective is to establish a structured and centralized environment where students can plan, execute, and monitor their academic projects with AI-assisted support and faculty guidance.

## 2. Problem Statement

Students undertaking academic projects frequently encounter difficulties during the initial planning and development stages.

Some of the common challenges include:

- Difficulty identifying suitable project ideas based on existing technical skills.
- Lack of clarity regarding project feasibility and implementation requirements.
- Difficulty defining project scope and expected outcomes.
- Uncertainty when selecting programming languages, frameworks, and development tools.
- Lack of structured project timelines and implementation milestones.
- Difficulty identifying technical and operational risks at an early stage.
- Inconsistent tracking of project activities and deadlines.
- Limited visibility into project progress for faculty members.
- Dependence on manual communication for project updates and reviews.

Traditional project supervision methods may not provide a single environment for managing all these activities.

Therefore, an integrated platform is required to assist students with project planning while providing faculty members with better visibility into student progress.

## 3. Project Objectives

The primary objectives of ProjectMentor AI are:

### Academic Objectives

- Simplify the academic project selection process.
- Help students understand project requirements before implementation.
- Encourage structured project planning and execution.
- Improve student participation in project development.
- Support effective communication between students and faculty.

### Technical Objectives

- Develop a centralized web-based academic project management platform.
- Integrate Artificial Intelligence into project evaluation and planning.
- Analyze student profiles and technical skill information.
- Generate project scope and technology recommendations.
- Create structured, week-wise implementation plans.
- Identify potential project risks and mitigation approaches.
- Maintain project milestones, tasks, and progress information.
- Implement secure authentication and role-based access control.

### Monitoring Objectives

- Provide students with visibility into their project progress.
- Enable faculty members to review assigned projects.
- Support milestone-level monitoring and feedback.
- Provide administrators with centralized user and assignment management.

## 4. Proposed Solution

ProjectMentor AI provides a unified solution combining AI-assisted academic guidance, project planning, progress monitoring, and faculty supervision.

The system begins with student registration and academic profile creation. Students provide relevant information about their education, technical skills, and project interests.

After completing the skill assessment, students can submit their proposed project ideas.

The AI integration evaluates the submitted information and assists in generating:

1. Project feasibility analysis.
2. Project scope and objectives.
3. Recommended technologies.
4. Week-wise implementation timelines.
5. Potential project risks.
6. Suggested mitigation strategies.
7. Project milestones and associated tasks.

Students can use the generated project plan to organize their development activities and monitor progress.

Faculty members can review assigned projects, monitor milestones, and provide academic feedback.

Administrators manage user roles and faculty-project assignments.

This approach combines automated assistance with human academic supervision rather than replacing the role of faculty members.

## 5. Scope of the Project

The scope of ProjectMentor AI covers the major activities involved in academic project planning and monitoring.

### Included in the Project Scope

- Student account management.
- Academic profile management.
- Technical skill assessment.
- Project idea submission.
- AI-assisted feasibility evaluation.
- Project scope definition.
- Technology recommendations.
- Project timeline generation.
- Risk assessment and mitigation suggestions.
- Milestone and task management.
- AI-based conversational guidance.
- Project progress monitoring.
- Faculty project supervision.
- Administrative user and assignment management.

### Intended Users

The platform is designed primarily for:

- Students undertaking academic projects.
- Faculty members supervising student projects.
- Administrators responsible for managing the platform.

## 6. Key Features and Functionalities

### 6.1 Student Module

The Student Module provides an integrated workspace for academic project planning and progress management.

**A. Student Registration and Authentication**

- Supports student account registration.
- Provides username-based login.
- Maintains authenticated user sessions.
- Uses role-based access to control available functionality.

**B. Academic Profile Management**

Students can maintain relevant academic and personal project information, including:

- Academic details.
- Educational background.
- Technical skills.
- Programming knowledge.
- Areas of interest.
- Project preferences.

This information provides context for AI-assisted recommendations.

**C. Skill Assessment**

The skill assessment component collects information about students' technical knowledge and capabilities.

The collected information can support:

- Understanding existing technical strengths.
- Identifying areas requiring improvement.
- Recommending suitable project technologies.
- Aligning project complexity with student capabilities.

**D. Project Submission**

Students can submit proposed academic projects with relevant details.

The submitted information acts as the basis for subsequent AI-assisted project evaluation and planning.

**E. Project Management**

Students can manage their project activities through:

- Project overview.
- Milestone tracking.
- Task management.
- Progress updates.
- Project status monitoring.
- AI-generated project guidance.

### 6.2 AI Project Guidance Module

The AI Project Guidance Module is a core component of the platform.

It integrates Google Gemini to support different stages of academic project planning.

| AI Component | Detailed Functionality |
|---|---|
| Skill Analysis | Uses available student profile and skill assessment information to support project recommendations. |
| Feasibility Analysis | Evaluates the practicality of the proposed project based on its objectives and requirements. |
| Scope Definition | Identifies project goals, major features, expected functionality, and implementation boundaries. |
| Technology Recommendation | Suggests suitable programming languages, frameworks, databases, and development tools. |
| Timeline Generation | Organizes project activities into structured weekly implementation plans. |
| Risk Assessment | Identifies potential technical and project-related challenges. |
| Mitigation Suggestions | Recommends possible approaches to reduce identified risks. |
| AI Mentor Chat | Provides a conversational interface for project-related questions and guidance. |
| Documentation Assistance | Supports the preparation of project-related documentation and written content. |

**AI-generated outputs are intended to assist students and should be reviewed and validated before being treated as final academic or technical decisions.**

### 6.3 Faculty Module

The Faculty Module supports academic supervision and project evaluation.

Its primary functionalities include:

- Faculty dashboard.
- Viewing assigned student projects.
- Accessing project information.
- Monitoring milestone completion.
- Reviewing student progress.
- Providing feedback and academic guidance.
- Viewing project health information.

The module aims to improve project visibility and support timely academic intervention.

### 6.4 Administration Module

The Administration Module provides centralized management capabilities.

Its functionalities include:

- Administrative dashboard.
- User management.
- Role management.
- Faculty management.
- Faculty-project assignment.
- Monitoring student information.
- Monitoring project information.
- Managing platform-level access.

Administrative functions are intended to be restricted to authorized users.

## 7. AI-Based Project Guidance Process

The AI workflow follows a structured sequence to convert a student-submitted project idea into an actionable development plan.

### Stage 1: Student Information Collection

The system collects relevant student information, including academic details, technical skills, and project interests.

### Stage 2: Project Idea Submission

The student submits a proposed project idea with its basic description and objectives.

### Stage 3: Project Evaluation

The AI component evaluates the submitted idea and assists in understanding its practicality, technical requirements, and possible implementation challenges.

### Stage 4: Project Scope Definition

The system generates a structured project scope describing:

- Project objectives.
- Main functionalities.
- Expected outcomes.
- Major components.
- Implementation boundaries.

### Stage 5: Technology Recommendation

The AI component suggests technologies based on project requirements and available student skill information.

Recommendations may include:

- Programming languages.
- Frontend frameworks.
- Backend frameworks.
- Database technologies.
- Development tools.
- Supporting libraries.

### Stage 6: Timeline Generation

The system organizes implementation activities into a week-wise plan.

Each stage can include:

- Development activities.
- Expected deliverables.
- Associated milestones.
- Suggested tasks.

### Stage 7: Risk Assessment

The AI component identifies potential risks, such as:

- Technical complexity.
- Integration challenges.
- Technology limitations.
- Resource constraints.
- Time management issues.

It also suggests possible mitigation approaches.

### Stage 8: Project Blueprint Creation

The generated information is organized into a project blueprint that can be used as a reference throughout project development.

### Stage 9: Progress Monitoring

Students track project milestones and tasks while faculty members monitor assigned project progress.

### AI Workflow Diagram

```text
       Student Registration / Login
                    |
                    v
          Academic Profile Setup
                    |
                    v
          Technical Skill Assessment
                    |
                    v
            Project Idea Submission
                    |
                    v
              AI Project Evaluation
                    |
          +---------+---------+
          |         |         |
          v         v         v
      Feasibility  Scope   Skill-Based
       Analysis  Definition  Analysis
          |         |         |
          +---------+---------+
                    |
                    v
          Technology Recommendation
                    |
                    v
          Week-wise Project Planning
                    |
                    v
              Risk Assessment
                    |
                    v
           AI Project Blueprint
                    |
                    v
          Milestone and Task Creation
                    |
                    v
            Progress Monitoring
                    |
                    v
               Faculty Review
```

## 8. Project Development Lifecycle

The platform organizes academic project activities into a structured lifecycle.

| Phase | Activity | Expected Output |
|---|---|---|
| Phase 1 | Student onboarding and profile creation | Student academic profile |
| Phase 2 | Technical skill assessment | Student skill information |
| Phase 3 | Project idea submission | Project proposal |
| Phase 4 | AI feasibility and scope analysis | Project evaluation and scope |
| Phase 5 | Technology recommendation | Proposed technology stack |
| Phase 6 | Timeline and risk planning | Implementation plan and risk details |
| Phase 7 | Project blueprint generation | Structured project blueprint |
| Phase 8 | Development and task tracking | Milestone and task progress |
| Phase 9 | Faculty monitoring | Academic feedback and review |

This lifecycle provides a consistent approach to organizing project activities and monitoring development progress.

## 9. System Architecture

The application follows a frontend-backend architecture with an integrated database and AI service.

### Architecture Diagram

```text
                    USERS
                      |
                      v
            React + TypeScript
                 Frontend
                      |
                      | REST API
                      |
                      v
                  FastAPI
                  Backend
                      |
           +----------+----------+
           |                     |
           v                     v
       Supabase              Google Gemini
       PostgreSQL            AI Integration
           |                     |
           +----------+----------+
                      |
                      v
          Academic Project Guidance
              and Management
                   System
```

### Architecture Description

| Layer | Responsibility |
|---|---|
| Presentation Layer | Provides user interfaces, dashboards, forms, and project information. |
| Application Layer | Handles API requests, business logic, validation, and application workflows. |
| Database Layer | Stores user profiles, projects, milestones, tasks, and related information. |
| AI Integration Layer | Supports project evaluation, recommendations, planning, and AI-assisted guidance. |
| Authentication Layer | Manages user authentication and authorized access to application functionality. |

### Frontend Architecture

The frontend is developed using React and TypeScript.

Its responsibilities include:

- Displaying role-specific dashboards.
- Managing user interactions.
- Collecting project and profile information.
- Displaying AI-generated results.
- Presenting project milestones and tasks.
- Communicating with backend APIs.
- Supporting navigation across application modules.

### Backend Architecture

The backend is developed using Python and FastAPI.

Its responsibilities include:

- Handling frontend API requests.
- Processing application business logic.
- Validating incoming data.
- Managing authentication and authorization checks.
- Interacting with the Supabase database.
- Communicating with the Gemini AI service.
- Organizing AI-generated project information.
- Managing project-related operations.

### AI Integration Architecture

Google Gemini is integrated through the backend.

The backend sends relevant project information to the AI service and processes the generated responses before making them available to the application.

This approach keeps AI credentials on the server side and separates AI processing from the frontend interface.

## 10. Technology Stack

| Category | Technology | Purpose |
|---|---|---|
| Frontend Framework | React | Building interactive user interfaces. |
| Programming Language | TypeScript | Providing structured and maintainable frontend code. |
| Build Tool | Vite | Frontend development and build management. |
| Backend Language | Python | Implementing application logic and integrations. |
| Backend Framework | FastAPI | Developing REST APIs and backend services. |
| Database | Supabase PostgreSQL | Storing application and project information. |
| Authentication | Supabase Auth | Managing user authentication. |
| AI Service | Google Gemini API | Supporting AI-based project guidance. |
| HTTP Client | HTTPX | Handling backend HTTP communication. |
| Version Control | Git | Managing source code changes. |
| Source Code Repository | GitHub | Maintaining and managing project source code. |
| Development Environment | Visual Studio Code | Application development and maintenance. |

## 11. System Modules and Responsibilities

The system is organized into interconnected functional modules.

| Module | Main Responsibility | Primary User |
|---|---|---|
| Authentication | Registration, login, and session management | All users |
| Student Profile | Academic and technical profile management | Student |
| Skill Assessment | Collecting technical skill information | Student |
| Project Management | Project proposal and project information management | Student |
| AI Guidance | Project evaluation and planning assistance | Student |
| Milestone Management | Organizing development activities | Student |
| Task Management | Tracking individual project tasks | Student |
| Mentor Chat | Conversational academic project assistance | Student |
| Faculty Management | Monitoring and reviewing assigned projects | Faculty |
| Administration | Managing roles and faculty assignments | Administrator |

The modules are designed to work together while maintaining separation of responsibilities and user permissions.

## 12. Database and Data Management

The platform uses Supabase PostgreSQL as its primary database.

The database is responsible for maintaining structured information required for user management, project planning, AI guidance, and progress tracking.

### Major Data Categories

**A. User Information**

Stores relevant user details, profile information, and role information.

**B. Student Skills**

Maintains student technical skill assessment information.

**C. Project Information**

Stores project proposals, descriptions, objectives, and project status.

**D. Project Blueprint**

Maintains AI-generated project planning information and recommendations.

**E. Milestones and Tasks**

Stores project milestones, individual tasks, and progress-related information.

**F. Risk Information**

Maintains identified project risks and associated mitigation suggestions.

**G. Mentor Conversations**

Stores project-related mentor conversations and messages, subject to the application's data retention and access policies.

### Data Management Approach

- Structured relational database storage.
- User-linked records.
- Project-related data organization.
- Role-based access restrictions.
- Database-level Row Level Security policies.
- Backend-side data validation.
- Controlled access to project information.

The database provides a centralized source of information for the different application modules.

## 13. Security and Access Control

Security is an important consideration in ProjectMentor AI because the platform manages user accounts, academic information, and project-related data.

The application incorporates the following security practices:

### Authentication

- Supabase-based authentication.
- User session management.
- Authenticated access to protected application functionality.

### Authorization

- Role-based access control.
- Separate functionality for Students, Faculty, and Administrators.
- Backend-side role validation.
- Authorized faculty-project access.

### Data Protection

- Supabase Row Level Security policies.
- Student project ownership verification.
- Restricted access to project-related records.
- Secure management of API credentials.
- Server-side AI service integration.

### Backend Security

- Request validation.
- Authentication verification.
- Access permission checks.
- Controlled database operations.
- Appropriate error handling.

These controls are intended to ensure that users can access only the information and operations permitted by their assigned roles.

## 14. Expected Project Outcomes

ProjectMentor AI is intended to provide improvements in academic project planning, management, and supervision.

### Benefits for Students

- Better understanding of project requirements.
- More structured project planning.
- Technology recommendations based on project needs.
- Improved organization of development activities.
- Visibility into milestones and task progress.
- Access to AI-assisted academic guidance.

### Benefits for Faculty

- Centralized visibility into assigned projects.
- Easier monitoring of student progress.
- Structured milestone-level reviews.
- Improved feedback and supervision.
- Better identification of projects requiring additional attention.

### Benefits for Administrators

- Centralized user and role management.
- Organized faculty-project assignments.
- Improved visibility into platform activities.
- Consistent management of academic project information.

### Overall Outcomes

- Centralized academic project management.
- Structured project development workflows.
- AI-assisted project planning.
- Improved student-faculty coordination.
- Better project progress visibility.
- More organized academic supervision.

## 15. Quality Assurance and Testing

Quality assurance is necessary to verify the correctness, reliability, security, and usability of the application.

The following testing areas are relevant to the platform:

| Testing Area | Validation Focus |
|---|---|
| Authentication Testing | Registration, login, and session handling. |
| Profile Testing | Student profile creation and updates. |
| Skill Assessment Testing | Skill information submission and retrieval. |
| Project Testing | Project creation and project information management. |
| AI Integration Testing | AI service communication and generated response handling. |
| Blueprint Testing | Project scope, technology, timeline, and risk information. |
| Milestone Testing | Milestone creation and progress management. |
| Task Testing | Task creation, updates, and status tracking. |
| Faculty Testing | Assigned project access and review operations. |
| Admin Testing | User, role, and assignment management. |
| Security Testing | Authentication, authorization, ownership, and RLS policies. |
| Error Handling Testing | Handling temporary service failures and invalid requests. |

Testing should be performed across all major modules before production deployment.

## 16. Project Limitations

The following considerations are relevant to the current scope of the platform:

- AI-generated recommendations may require faculty validation.
- AI response quality depends on the clarity and completeness of submitted information.
- AI service availability may affect response times.
- Technology recommendations should be reviewed against actual project constraints.
- Project timelines are recommendations and may require adjustment during implementation.
- The accuracy of progress information depends on timely student updates.
- The platform's operational performance depends on the availability of its backend, database, and external AI services.

These limitations can be addressed progressively through validation, monitoring, and further development.

## 17. Future Enhancements

The platform can be extended with additional capabilities to improve functionality and scalability.

### AI Improvements

- More advanced AI response validation.
- Improved personalized project recommendations.
- Context-aware mentorship.
- Automated project progress summaries.
- Enhanced risk prediction and mitigation guidance.

### Project Management Improvements

- Automated deadline reminders.
- Project calendar and scheduling.
- Advanced milestone reporting.
- Project performance analytics.
- More detailed project health indicators.

### Communication Improvements

- Email notifications.
- In-app notifications.
- Faculty-student communication enhancements.
- Scheduled project review reminders.

### Platform Improvements

- Background processing for long-running AI operations.
- Improved monitoring and logging.
- Expanded automated testing.
- Production deployment.
- Performance optimization.
- Additional reporting capabilities.

## 18. Conclusion

ProjectMentor AI combines Artificial Intelligence, academic project management, and faculty mentorship into a unified web-based platform.

The system is designed to support students throughout the academic project lifecycle, beginning with project idea submission and continuing through feasibility analysis, scope definition, technology selection, timeline planning, risk assessment, and progress monitoring.

By integrating Google Gemini with a structured backend and centralized database, the platform provides AI-assisted recommendations while maintaining faculty involvement in academic supervision.

The system aims to improve the organization of academic projects, support informed technical decisions, and provide better visibility into student progress.

ProjectMentor AI represents an approach to making academic project planning and supervision more structured, accessible, and efficient through the use of Artificial Intelligence.

---

## Project Information

| Detail | Description |
|---|---|
| Project Name | ProjectMentor AI |
| Project Category | AI-Based Academic Project Guidance and Mentorship |
| Frontend | React and TypeScript |
| Backend | Python and FastAPI |
| Database | Supabase PostgreSQL |
| Authentication | Supabase Auth |
| AI Integration | Google Gemini |
| Version Control | Git and GitHub |
| Repository | [ProjectMentor AI – GitHub](https://github.com/mohanbankuru25/AI-Project-Guidance-System) |

---

<p align="center">
  <b>ProjectMentor AI</b><br>
  Intelligent Guidance. Structured Planning. Better Project Development.
</p>
