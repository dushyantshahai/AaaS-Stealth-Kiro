# Design Document: Stealth AaaS Platform

## Overview

Stealth AaaS is a B2B assessment platform that enables Indian educational institutes to generate curriculum-accurate MCQ assessments in under 1 minute using RAG (Retrieval-Augmented Generation) with Anthropic API. The system is built on a three-tier architecture supporting Admin, Professor, and Student roles with real-time analytics, auto-grading, and instant feedback capabilities.

The platform addresses the core pain point of manual assessment creation and grading by automating MCQ generation from uploaded documents (PDF, DOC, DOCX) and providing instant, fair evaluations. Admins upload documents which are automatically processed to generate a table of contents (TOC) and organize content hierarchically with page-aware chunking at topic and sub-topic levels. The hierarchical content organization (Subject → Book → Chapter (pages x to y) → Topic (pages x to y) → Sub-Topic (pages x to y)) ensures assessments remain syllabus-grounded and curriculum-accurate.

## Architecture

### High-Level System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Client Layer                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Admin Portal │  │ Professor    │  │ Student      │           │
│  │              │  │ Dashboard    │  │ Assessment   │           │
│  │ (Content Mgmt)  │ (Assessment  │  │ Interface    │           │
│  │              │  │  Creation)   │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    API Gateway & Auth Layer                      │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ Authentication (JWT), Authorization (RBAC), Rate Limiting│   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    Business Logic Layer                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Content      │  │ Assessment   │  │ Analytics    │           │
│  │ Management   │  │ Engine       │  │ Engine       │           │
│  │ Service      │  │              │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ MCQ          │  │ Grading      │  │ User         │           │
│  │ Generation   │  │ Service      │  │ Management   │           │
│  │ Service      │  │              │  │ Service      │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    Data & Integration Layer                      │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Database     │  │ PDF          │  │ Anthropic    │           │
│  │ (PostgreSQL) │  │ Processing   │  │ API Client   │           │
│  │              │  │ Service      │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
│  ┌──────────────┐  ┌──────────────┐                             │
│  │ Cache Layer  │  │ Message Queue│                             │
│  │ (Redis)      │  │ (for async   │                             │
│  │              │  │  operations) │                             │
│  └──────────────┘  └──────────────┘                             │
└─────────────────────────────────────────────────────────────────┘
```

### Key Architectural Decisions

1. **Microservices-Oriented**: Separate services for content management, MCQ generation, grading, and analytics enable independent scaling and maintenance.

2. **Asynchronous Processing**: PDF processing and MCQ generation use message queues to prevent blocking and enable long-running operations.

3. **Caching Strategy**: Redis caches frequently accessed data (content hierarchy, MCQs, user permissions) to reduce database load and improve response times.

4. **RAG Integration**: Anthropic API is called with retrieved PDF chunks to generate contextually accurate MCQs within the 1-minute SLA.

5. **Real-Time Analytics**: WebSocket connections enable live dashboard updates as students submit assessments.

## Components and Interfaces

### 1. Authentication & Authorization Service

**Responsibility**: Manage user authentication, session management, and role-based access control.

**Key Interfaces**:
- `authenticate(email, password) → AuthToken`
- `validateToken(token) → User`
- `checkPermission(user, resource, action) → boolean`
- `createSession(user) → Session`
- `invalidateSession(sessionId) → void`

**Data Models**:
```
User {
  id: UUID
  email: string
  passwordHash: string
  role: enum(Admin, Professor, Student)
  instituteId: UUID
  status: enum(Active, Inactive)
  createdAt: timestamp
  lastLoginAt: timestamp
}

AuthToken {
  token: string
  userId: UUID
  expiresAt: timestamp
  role: enum(Admin, Professor, Student)
}
```

### 2. Content Management Service

**Responsibility**: Manage hierarchical content organization automatically generated from TOC (Subject → Book → Chapter → Topic → Sub-Topic) with page references and chunk associations.

**Key Interfaces**:
- `createHierarchyFromTOC(documentId, tocStructure) → HierarchyTree`
- `getHierarchy(instituteId) → HierarchyTree`
- `getHierarchyWithPageRanges(instituteId) → HierarchyTreeWithPages`
- `associateChunksWithHierarchy(hierarchyNodeId, chunkIds) → void`
- `deleteContent(contentId, cascadeDelete) → void`

**Data Models**:
```
Subject {
  id: UUID
  name: string
  stream: enum(Commerce, Arts, Science)
  instituteId: UUID
  createdAt: timestamp
}

Book {
  id: UUID
  name: string
  subjectId: UUID
  documentId: UUID
  createdAt: timestamp
}

Chapter {
  id: UUID
  name: string
  bookId: UUID
  startPage: integer
  endPage: integer
  createdAt: timestamp
}

Topic {
  id: UUID
  name: string
  chapterId: UUID
  startPage: integer
  endPage: integer
  createdAt: timestamp
}

SubTopic {
  id: UUID
  name: string
  topicId: UUID
  startPage: integer
  endPage: integer
  chunkIds: UUID[]
  createdAt: timestamp
}
```

### 3. Document Processing Service

**Responsibility**: Handle document uploads (PDF, DOC, DOCX), text extraction, automatic TOC generation, and intelligent chunking with page number preservation.

**Key Interfaces**:
- `uploadDocument(file, adminId, instituteId) → Document`
- `generateTableOfContents(documentId) → TOC`
- `extractAndChunkByPageRange(documentId, tocStructure) → Chunk[]`
- `getChunksForTopicOrSubTopic(topicId) → Chunk[]`
- `validateDocumentFormat(file) → boolean`

**Data Models**:
```
Document {
  id: UUID
  filename: string
  fileSize: integer
  fileType: enum(PDF, DOC, DOCX)
  uploadedBy: UUID
  instituteId: UUID
  uploadedAt: timestamp
  status: enum(Uploaded, Processing, Ready, Failed)
  errorMessage: string
}

TableOfContents {
  id: UUID
  documentId: UUID
  structure: HierarchyNode[]
  generatedAt: timestamp
}

HierarchyNode {
  id: UUID
  level: enum(Subject, Book, Chapter, Topic, SubTopic)
  name: string
  startPage: integer
  endPage: integer
  children: HierarchyNode[]
}

Chunk {
  id: UUID
  documentId: UUID
  content: string
  startPage: integer
  endPage: integer
  hierarchyLevel: enum(Topic, SubTopic)
  hierarchyNodeId: UUID
  createdAt: timestamp
}
```

### 4. MCQ Generation Service

**Responsibility**: Generate curriculum-accurate MCQs using Anthropic API with RAG, validate structure, and store with metadata including page references.

**Key Interfaces**:
- `generateMCQs(topicId, numQuestions, difficultyLevel) → MCQ[]`
- `generateMCQsForSubTopic(subTopicId, numQuestions, difficultyLevel) → MCQ[]`
- `validateMCQStructure(mcq) → boolean`
- `storeMCQs(mcqs, hierarchyNodeId) → void`
- `getMCQsForTopic(topicId) → MCQ[]`
- `getMCQsForSubTopic(subTopicId) → MCQ[]`
- `getMCQsForAssessment(assessmentId) → MCQ[]`

**Data Models**:
```
MCQ {
  id: UUID
  hierarchyNodeId: UUID
  hierarchyLevel: enum(Topic, SubTopic)
  questionText: string
  options: Option[]
  correctAnswerIndex: integer
  difficultyLevel: enum(Easy, Medium, Hard)
  explanation: string
  sourceChunkIds: UUID[]
  pageRangeStart: integer
  pageRangeEnd: integer
  generatedAt: timestamp
}

Option {
  index: integer
  text: string
  isCorrect: boolean
}
```

### 5. Assessment Service

**Responsibility**: Create assessments from sub-topics, configure parameters, and manage assessment instances.

**Key Interfaces**:
- `createAssessment(name, subTopicIds, config) → Assessment`
- `assignAssessmentToBatch(assessmentId, batchId, availabilityWindow) → void`
- `getAssessmentForStudent(assessmentId, studentId) → AssessmentInstance`
- `validateStudentAccess(studentId, assessmentId) → boolean`
- `getAssessmentConfig(assessmentId) → AssessmentConfig`

**Data Models**:
```
Assessment {
  id: UUID
  name: string
  subTopicIds: UUID[]
  createdBy: UUID
  createdAt: timestamp
  config: AssessmentConfig
}

AssessmentConfig {
  timeLimit: integer (minutes)
  passingScore: integer (percentage)
  shuffleQuestions: boolean
  allowPartialSubmission: boolean
  showFeedbackImmediately: boolean
}

AssessmentInstance {
  id: UUID
  assessmentId: UUID
  studentId: UUID
  batchId: UUID
  startedAt: timestamp
  submittedAt: timestamp
  status: enum(NotStarted, InProgress, Submitted, Graded)
  availabilityStart: timestamp
  availabilityEnd: timestamp
}
```

### 6. Student Assessment Interface Service

**Responsibility**: Manage student interactions with assessments (viewing, answering, submitting).

**Key Interfaces**:
- `getAssessmentQuestions(assessmentInstanceId) → MCQ[]`
- `recordAnswer(assessmentInstanceId, questionId, selectedOptionIndex) → void`
- `getStudentAnswers(assessmentInstanceId) → StudentAnswer[]`
- `submitAssessment(assessmentInstanceId) → SubmissionResult`
- `lockAssessment(assessmentInstanceId) → void`

**Data Models**:
```
StudentAnswer {
  id: UUID
  assessmentInstanceId: UUID
  questionId: UUID
  selectedOptionIndex: integer
  recordedAt: timestamp
}

SubmissionResult {
  assessmentInstanceId: UUID
  submittedAt: timestamp
  totalQuestions: integer
  questionsAnswered: integer
  score: integer
  percentage: float
}
```

### 7. Grading Service

**Responsibility**: Auto-grade assessments, calculate scores, and generate feedback.

**Key Interfaces**:
- `gradeAssessment(assessmentInstanceId) → GradingResult`
- `calculateScore(correctCount, totalCount) → integer`
- `generateFeedback(assessmentInstanceId, gradingResult) → Feedback`
- `getSubTopicWisePerformance(assessmentInstanceId) → SubTopicPerformance[]`

**Data Models**:
```
GradingResult {
  assessmentInstanceId: UUID
  totalQuestions: integer
  correctAnswers: integer
  incorrectAnswers: integer
  score: integer
  percentage: float
  gradedAt: timestamp
}

Feedback {
  assessmentInstanceId: UUID
  overallScore: integer
  overallPercentage: float
  questionFeedback: QuestionFeedback[]
  subTopicBreakdown: SubTopicPerformance[]
}

QuestionFeedback {
  questionId: UUID
  studentAnswer: string
  correctAnswer: string
  explanation: string
  isCorrect: boolean
}

SubTopicPerformance {
  subTopicId: UUID
  subTopicName: string
  questionsAttempted: integer
  questionsCorrect: integer
  percentage: float
}
```

### 8. Analytics Service

**Responsibility**: Calculate and provide real-time performance metrics at batch, student, and question levels.

**Key Interfaces**:
- `getBatchAnalytics(batchId, dateRange) → BatchAnalytics`
- `getStudentAnalytics(studentId, dateRange) → StudentAnalytics`
- `getQuestionAnalytics(assessmentId) → QuestionAnalytics[]`
- `getSubTopicAnalytics(subTopicId, dateRange) → SubTopicAnalytics`
- `subscribeToRealtimeUpdates(batchId) → WebSocketConnection`

**Data Models**:
```
BatchAnalytics {
  batchId: UUID
  totalStudents: integer
  assessmentsCompleted: integer
  completionRate: float
  averageScore: float
  averageTimeSpent: integer (seconds)
  studentPerformance: StudentPerformanceSummary[]
}

StudentPerformanceSummary {
  studentId: UUID
  studentName: string
  assessmentsCompleted: integer
  averageScore: float
  lastAssessmentScore: float
  lastAssessmentTime: timestamp
}

QuestionAnalytics {
  questionId: UUID
  questionText: string
  totalAttempts: integer
  correctAttempts: integer
  correctPercentage: float
  commonIncorrectAnswers: OptionAnalysis[]
}

OptionAnalysis {
  optionIndex: integer
  optionText: string
  selectCount: integer
  percentage: float
}
```

### 9. User Management Service

**Responsibility**: Create, update, and manage users with role-based access control.

**Key Interfaces**:
- `createUser(email, role, instituteId) → User`
- `updateUserRole(userId, newRole) → void`
- `deactivateUser(userId) → void`
- `getUserList(instituteId, filters) → User[]`
- `sendInvitation(email, role, instituteId) → void`

**Data Models**: (See Authentication Service)

### 10. Batch Management Service

**Responsibility**: Create and manage student batches (cohorts aligned to classes or subjects).

**Key Interfaces**:
- `createBatch(name, subjectId, instituteId) → Batch`
- `addStudentsToBatch(batchId, studentIds) → void`
- `removeStudentFromBatch(batchId, studentId) → void`
- `getBatchStudents(batchId) → Student[]`
- `getBatchesForProfessor(professorId) → Batch[]`

**Data Models**:
```
Batch {
  id: UUID
  name: string
  subjectId: UUID
  instituteId: UUID
  createdBy: UUID
  createdAt: timestamp
  studentCount: integer
}

BatchMembership {
  id: UUID
  batchId: UUID
  studentId: UUID
  joinedAt: timestamp
}
```

## Data Models

### Core Entity Relationships

```
Institute
  ├── Subject (stream: Commerce/Arts/Science)
  │   ├── Book
  │   │   ├── Chapter
  │   │   │   ├── Topic
  │   │   │   │   └── SubTopic
  │   │   │   │       ├── Chunks (from PDFs)
  │   │   │   │       └── MCQs
  │   │   │   │           └── Assessment
  │   │   │   │               └── AssessmentInstance
  │   │   │   │                   ├── StudentAnswers
  │   │   │   │                   └── GradingResult
  │   └── Batch
  │       ├── Students
  │       └── Assessments (assigned)
  ├── PDFs
  │   └── Chunks
  ├── Users (Admin, Professor, Student)
  └── Settings

Assessment
  ├── SubTopics (multiple)
  ├── MCQs (derived from SubTopics)
  └── AssessmentInstances (one per student per batch)
```

### Database Schema Overview

**Key Tables**:
- `users` - User accounts with roles
- `institutes` - Educational organizations
- `subjects` - Courses within streams
- `books` - Textbooks for subjects
- `chapters` - Sections within books
- `topics` - Topics within chapters
- `sub_topics` - Finest granularity content units
- `pdfs` - Uploaded textbook files
- `chunks` - Text segments from PDFs with page numbers
- `sub_topic_chunks` - Association between sub-topics and chunks
- `mcqs` - Generated multiple choice questions
- `assessments` - Assessment configurations
- `assessment_instances` - Student-specific assessment instances
- `student_answers` - Student responses to questions
- `grading_results` - Auto-grading results
- `batches` - Student cohorts
- `batch_memberships` - Student-batch associations
- `analytics_cache` - Pre-calculated analytics for performance

## Correctness Properties

A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.

### Property 1: PDF Upload Validation
*For any* PDF file, if the file format is invalid or exceeds 50MB, the upload SHALL be rejected with a descriptive error message.
**Validates: Requirements 1.1, 1.4**

### Property 2: Page Number Preservation
*For any* PDF chunk extracted from an uploaded document, the chunk SHALL retain its original page number reference.
**Validates: Requirements 1.2, 3.2**

### Property 3: Metadata Completeness
*For any* uploaded PDF, the system SHALL store all required metadata (filename, upload date, admin ID) and make it retrievable.
**Validates: Requirements 1.3, 3.3**

### Property 4: Content Hierarchy Integrity
*For any* content hierarchy query, the system SHALL return the complete tree structure with all parent-child relationships intact and page references preserved.
**Validates: Requirements 2.7**

### Property 5: Chunk Association Validation
*For any* sub-topic, when chunks are associated, the system SHALL validate that all chunks exist, belong to uploaded PDFs, and have page number references.
**Validates: Requirements 2.6, 3.4**

### Property 6: MCQ Structure Validation
*For any* MCQ generated by Anthropic API, the question SHALL have exactly one correct answer and 3-4 distractors.
**Validates: Requirements 4.3**

### Property 7: MCQ Generation Performance
*For any* sub-topic with associated chunks, MCQ generation SHALL complete within 1 minute.
**Validates: Requirements 4.5**

### Property 8: MCQ Metadata Storage
*For any* generated MCQ, the system SHALL store all required metadata (sub-topic ID, generation timestamp, difficulty level, source chunks, page references).
**Validates: Requirements 4.4**

### Property 9: Assessment Instance Creation
*For any* assessment assigned to a batch, the system SHALL create exactly one assessment instance for each student in the batch.
**Validates: Requirements 6.2**

### Property 10: Student Access Control
*For any* student attempting to access an assessment, the system SHALL verify batch membership before granting access.
**Validates: Requirements 6.4, 6.5**

### Property 11: Answer Preservation
*For any* student navigating between assessment questions, previously selected answers SHALL be preserved and retrievable.
**Validates: Requirements 7.3**

### Property 12: Assessment Locking
*For any* submitted assessment, the system SHALL lock it from further modifications and record the submission timestamp.
**Validates: Requirements 7.5**

### Property 13: Auto-Grading Accuracy
*For any* submitted assessment, the system SHALL automatically grade all responses against correct answers with 100% accuracy.
**Validates: Requirements 8.1, 8.2**

### Property 14: Feedback Completeness
*For any* graded assessment, the system SHALL display feedback including correct answers, student answers, and explanations.
**Validates: Requirements 8.3, 8.4**

### Property 15: Sub-Topic Performance Breakdown
*For any* assessment with multiple sub-topics, the system SHALL calculate and display performance metrics for each sub-topic.
**Validates: Requirements 8.5**

### Property 16: Batch-Level Analytics Accuracy
*For any* batch, the system SHALL calculate batch-level metrics (average score, completion rate, time taken) accurately from all student submissions.
**Validates: Requirements 9.1**

### Property 17: Real-Time Analytics Updates
*For any* analytics dashboard, when a student submits an assessment, the dashboard SHALL reflect updated metrics within 2 seconds.
**Validates: Requirements 9.4**

### Property 18: Analytics Filtering
*For any* analytics filter applied (date range, topic), the system SHALL recalculate and display filtered results accurately.
**Validates: Requirements 9.5**

### Property 19: User Role Assignment
*For any* user created by an admin, the system SHALL assign the specified role and institute association correctly.
**Validates: Requirements 10.1**

### Property 20: Permission Updates
*For any* user role modification, the system SHALL update permissions immediately and enforce new permissions on subsequent requests.
**Validates: Requirements 10.3**

### Property 21: User Deactivation
*For any* deactivated user, the system SHALL prevent login and revoke access to all assessments.
**Validates: Requirements 10.4**

### Property 22: Cascade Deletion
*For any* content deletion with cascade enabled, the system SHALL delete all child items and associated assessments.
**Validates: Requirements 11.3**

### Property 23: Settings Application
*For any* institute setting update, the system SHALL apply new settings to assessments created after the update.
**Validates: Requirements 11.5**

### Property 24: Authentication Token Validity
*For any* valid user login, the system SHALL create a session and issue an authentication token that can be used for subsequent requests.
**Validates: Requirements 12.1, 12.2**

### Property 25: Authorization Enforcement
*For any* resource access request, the system SHALL verify the authentication token and enforce role-based permissions.
**Validates: Requirements 12.3, 12.4**

### Property 26: Session Invalidation
*For any* user logout, the system SHALL invalidate the session and token, preventing further use.
**Validates: Requirements 12.5**

### Property 27: Data Persistence Round-Trip
*For any* data created in the system (users, content, assessments, responses), the system SHALL persist it to the database and retrieve it accurately.
**Validates: Requirements 13.1, 13.2**

### Property 28: Referential Integrity
*For any* relationship between data entities, the system SHALL maintain referential integrity and prevent orphaned records.
**Validates: Requirements 13.3**

### Property 29: Error Logging
*For any* database operation failure, the system SHALL log the error and return an appropriate error response to the user.
**Validates: Requirements 13.4, 14.1**

### Property 30: Transient Error Recovery
*For any* transient error (network timeout), the system SHALL allow retry without data loss.
**Validates: Requirements 14.2**

### Property 31: Concurrent Request Handling
*For any* number of concurrent students taking assessments, the system SHALL handle requests without degradation in response time.
**Validates: Requirements 15.1**

### Property 32: Large PDF Processing
*For any* PDF up to 50MB, the system SHALL process it without timeout or memory issues.
**Validates: Requirements 15.2**

### Property 33: Analytics Query Performance
*For any* analytics query on typical datasets, the system SHALL return results within 2 seconds.
**Validates: Requirements 15.3**

### Property 34: Response Time SLA
*For any* typical operation, the system SHALL maintain response times below 500ms.
**Validates: Requirements 15.4**

## Error Handling

### Error Categories and Responses

**Authentication Errors**:
- Invalid credentials → 401 Unauthorized
- Expired token → 401 Unauthorized
- Missing token → 401 Unauthorized

**Authorization Errors**:
- Insufficient permissions → 403 Forbidden
- Resource not found → 404 Not Found
- Batch membership not verified → 403 Forbidden

**Validation Errors**:
- Invalid PDF format → 400 Bad Request with error details
- PDF exceeds size limit → 413 Payload Too Large
- Invalid assessment configuration → 400 Bad Request
- Duplicate content names → 409 Conflict

**Business Logic Errors**:
- MCQ generation timeout → 504 Gateway Timeout with retry option
- Assessment already submitted → 409 Conflict
- Batch not found → 404 Not Found
- Sub-topic has no chunks → 422 Unprocessable Entity

**System Errors**:
- Database connection failure → 500 Internal Server Error with retry guidance
- PDF processing failure → 500 Internal Server Error with error details
- Anthropic API failure → 503 Service Unavailable with retry option

### Error Response Format

```json
{
  "error": {
    "code": "ERROR_CODE",
    "message": "Human-readable error message",
    "details": {
      "field": "specific_field_name",
      "reason": "detailed_reason"
    },
    "timestamp": "2024-01-15T10:30:00Z",
    "requestId": "unique_request_id_for_debugging"
  }
}
```

### Resilience Strategies

1. **Retry Logic**: Transient errors (network timeouts, temporary API unavailability) trigger automatic retries with exponential backoff.
2. **Circuit Breaker**: Anthropic API calls use circuit breaker pattern to prevent cascading failures.
3. **Graceful Degradation**: If analytics cache is unavailable, system falls back to real-time calculation.
4. **Data Consistency**: All critical operations use transactions to ensure data consistency even on partial failures.

## Testing Strategy

### Dual Testing Approach

The testing strategy combines unit tests and property-based tests for comprehensive coverage:

**Unit Tests**: Verify specific examples, edge cases, and error conditions
- Test specific user scenarios (e.g., student submitting assessment with all correct answers)
- Test boundary conditions (e.g., PDF exactly 50MB, assessment with 0 questions)
- Test error scenarios (e.g., invalid PDF format, network timeout)
- Test integration points between services

**Property-Based Tests**: Verify universal properties across all inputs
- Test that properties hold for any valid input combination
- Use randomized input generation to explore edge cases
- Verify invariants are maintained across operations
- Test round-trip properties (e.g., create → retrieve → verify)

### Property-Based Testing Configuration

- **Framework**: Hypothesis (Python) or fast-check (TypeScript/JavaScript)
- **Iterations**: Minimum 100 iterations per property test
- **Shrinking**: Automatic shrinking of failing examples to minimal reproducible cases
- **Tagging**: Each test tagged with feature name and property number

**Test Tag Format**:
```
Feature: stealth-aaas, Property {number}: {property_text}
```

**Example**:
```
Feature: stealth-aaas, Property 1: PDF Upload Validation
Feature: stealth-aaas, Property 13: Auto-Grading Accuracy
```

### Test Coverage Areas

1. **Content Management**: Hierarchy creation, chunk association, retrieval
2. **MCQ Generation**: API integration, structure validation, performance
3. **Assessment Lifecycle**: Creation, assignment, student access, submission
4. **Grading**: Auto-grading accuracy, feedback generation, performance breakdown
5. **Analytics**: Batch metrics, real-time updates, filtering
6. **Authentication & Authorization**: Login, token validation, permission enforcement
7. **Data Persistence**: CRUD operations, referential integrity, cascade deletion
8. **Error Handling**: Error messages, retry logic, system stability
9. **Performance**: Concurrent requests, large file processing, query response times
10. **Integration**: End-to-end workflows (upload PDF → create assessment → student takes test → view feedback)

### Test Execution Strategy

- Run property tests on every commit (CI/CD pipeline)
- Run full test suite before releases
- Monitor test coverage to maintain >80% code coverage
- Use property test failures to identify edge cases for unit test coverage
- Perform load testing before production deployment



### 11. Notification Service

**Responsibility**: Send notifications to professors and students about assessment events and analytics updates.

**Key Interfaces**:
- `notifyProfessorOnSubmission(professorId, assessmentId, studentName) → void`
- `notifyProfessorOnAnalyticsUpdate(professorId, batchId, metrics) → void`
- `notifyStudentOnFeedback(studentId, assessmentId, score) → void`
- `sendBulkNotification(userIds, message) → void`
- `getNotificationPreferences(userId) → NotificationPreferences`
- `updateNotificationPreferences(userId, preferences) → void`

**Data Models**:
```
Notification {
  id: UUID
  userId: UUID
  type: enum(AssessmentSubmission, AnalyticsUpdate, FeedbackReady, SystemAlert)
  title: string
  message: string
  relatedEntityId: UUID
  relatedEntityType: string
  isRead: boolean
  createdAt: timestamp
  readAt: timestamp
}

NotificationPreferences {
  userId: UUID
  emailOnSubmission: boolean
  emailOnAnalyticsUpdate: boolean
  inAppNotifications: boolean
  notificationFrequency: enum(Immediate, Daily, Weekly)
}
```

### 12. Reporting and Export Service

**Responsibility**: Generate and export analytics reports in multiple formats for institutional records and compliance.

**Key Interfaces**:
- `generateBatchReport(batchId, dateRange, format) → Report`
- `generateStudentReport(studentId, dateRange, format) → Report`
- `generateAssessmentReport(assessmentId, format) → Report`
- `exportAnalyticsToPDF(batchId, dateRange) → PDFFile`
- `exportAnalyticsToExcel(batchId, dateRange) → ExcelFile`
- `schedulePeriodicReport(batchId, frequency, recipients) → ScheduledReport`

**Data Models**:
```
Report {
  id: UUID
  type: enum(Batch, Student, Assessment)
  entityId: UUID
  generatedBy: UUID
  generatedAt: timestamp
  dateRange: DateRange
  format: enum(PDF, Excel, JSON)
  fileUrl: string
  expiresAt: timestamp
}

ScheduledReport {
  id: UUID
  batchId: UUID
  frequency: enum(Daily, Weekly, Monthly)
  recipients: string[] (email addresses)
  lastGeneratedAt: timestamp
  nextGenerationAt: timestamp
  isActive: boolean
}

DateRange {
  startDate: date
  endDate: date
}
```

### 13. Content Versioning Service

**Responsibility**: Track changes to assessments and content for audit trails and compliance.

**Key Interfaces**:
- `createContentVersion(contentId, contentType, changes, userId) → ContentVersion`
- `getContentHistory(contentId) → ContentVersion[]`
- `rollbackToVersion(contentId, versionId) → void`
- `getAssessmentVersions(assessmentId) → AssessmentVersion[]`
- `compareVersions(versionId1, versionId2) → VersionDifference`

**Data Models**:
```
ContentVersion {
  id: UUID
  contentId: UUID
  contentType: enum(Subject, Book, Chapter, Topic, SubTopic, MCQ, Assessment)
  versionNumber: integer
  previousVersionId: UUID
  changes: ChangeLog
  changedBy: UUID
  changedAt: timestamp
  changeReason: string
}

ChangeLog {
  fieldName: string
  oldValue: any
  newValue: any
  changeType: enum(Created, Modified, Deleted)
}

AssessmentVersion {
  id: UUID
  assessmentId: UUID
  versionNumber: integer
  mcqIds: UUID[]
  config: AssessmentConfig
  createdAt: timestamp
  createdBy: UUID
}

VersionDifference {
  version1Id: UUID
  version2Id: UUID
  differences: FieldDifference[]
}

FieldDifference {
  fieldName: string
  version1Value: any
  version2Value: any
}
```

### 14. Audit Logging Service

**Responsibility**: Maintain comprehensive audit trails for compliance and security monitoring.

**Key Interfaces**:
- `logAction(userId, action, entityType, entityId, details) → void`
- `getAuditLog(filters) → AuditLog[]`
- `getUserActivityLog(userId, dateRange) → AuditLog[]`
- `getEntityChangeLog(entityId, entityType) → AuditLog[]`
- `exportAuditLog(dateRange, format) → File`

**Data Models**:
```
AuditLog {
  id: UUID
  userId: UUID
  action: enum(Create, Read, Update, Delete, Login, Logout, Export, Download)
  entityType: enum(User, Assessment, SubTopic, MCQ, StudentAnswer, Batch)
  entityId: UUID
  details: object
  ipAddress: string
  userAgent: string
  timestamp: timestamp
  status: enum(Success, Failure)
  errorMessage: string
}
```

## Updated Architecture with New Services

```
┌─────────────────────────────────────────────────────────────────┐
│                        Client Layer                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Admin Portal │  │ Professor    │  │ Student      │           │
│  │              │  │ Dashboard    │  │ Assessment   │           │
│  │ (Content Mgmt)  │ (Assessment  │  │ Interface    │           │
│  │              │  │  Creation)   │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    API Gateway & Auth Layer                      │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ Authentication (JWT), Authorization (RBAC), Rate Limiting│   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    Business Logic Layer                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Content      │  │ Assessment   │  │ Analytics    │           │
│  │ Management   │  │ Engine       │  │ Engine       │           │
│  │ Service      │  │              │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ MCQ          │  │ Grading      │  │ User         │           │
│  │ Generation   │  │ Service      │  │ Management   │           │
│  │ Service      │  │              │  │ Service      │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Notification │  │ Reporting &  │  │ Content      │           │
│  │ Service      │  │ Export       │  │ Versioning   │           │
│  │              │  │ Service      │  │ Service      │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
│  ┌──────────────┐                                               │
│  │ Audit        │                                               │
│  │ Logging      │                                               │
│  │ Service      │                                               │
│  └──────────────┘                                               │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    Data & Integration Layer                      │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Database     │  │ PDF          │  │ Anthropic    │           │
│  │ (PostgreSQL) │  │ Processing   │  │ API Client   │           │
│  │              │  │ Service      │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐           │
│  │ Cache Layer  │  │ Message Queue│  │ Email        │           │
│  │ (Redis)      │  │ (for async   │  │ Service      │           │
│  │              │  │  operations) │  │              │           │
│  └──────────────┘  └──────────────┘  └──────────────┘           │
└─────────────────────────────────────────────────────────────────┘
```

## Enhanced Data Models with New Services

### Database Schema Overview (Updated)

**Key Tables** (additions):
- `notifications` - User notifications for events
- `notification_preferences` - User notification settings
- `reports` - Generated analytics reports
- `scheduled_reports` - Periodic report configurations
- `content_versions` - Version history for content and assessments
- `audit_logs` - Comprehensive audit trail for compliance

### Notification System Integration

The Notification Service integrates with:
- **Assessment Service**: Triggers notifications when students submit assessments
- **Analytics Service**: Sends real-time updates to professors when metrics change
- **Grading Service**: Notifies students when feedback is ready
- **User Management**: Respects user notification preferences

### Reporting System Integration

The Reporting and Export Service integrates with:
- **Analytics Service**: Retrieves metrics for report generation
- **Assessment Service**: Gathers assessment data
- **Grading Service**: Includes grading results in reports
- **Email Service**: Sends scheduled reports to recipients

### Content Versioning Integration

The Content Versioning Service integrates with:
- **Content Management Service**: Tracks all content changes
- **Assessment Service**: Maintains assessment version history
- **Audit Logging Service**: Records who made changes and when

### Audit Logging Integration

The Audit Logging Service integrates with:
- **All Services**: Logs all significant actions across the platform
- **Authentication Service**: Logs login/logout events
- **User Management Service**: Logs user creation/modification
- **Content Management Service**: Logs content changes
- **Assessment Service**: Logs assessment creation and assignment
- **Grading Service**: Logs grading operations

