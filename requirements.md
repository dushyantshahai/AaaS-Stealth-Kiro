# Requirements Document: Stealth AaaS Platform

## Introduction

Stealth AaaS is a B2B assessment platform designed for Indian educational institutes (coaching centers and colleges) serving Std. 11+ students across Commerce, Arts, and Science streams. The platform leverages Retrieval-Augmented Generation (RAG) with Anthropic API to generate syllabus-grounded, curriculum-accurate MCQ assessments in under 1 minute. Admins upload textbook documents (PDF, DOC, DOCX), which are automatically processed to generate a table of contents and organize content hierarchically with page-aware chunking at topic and sub-topic levels. The system supports three distinct user roles (Admin, Professor, Student) and provides real-time analytics, auto-grading, and instant feedback to reduce professor workload by 60% and eliminate manual grading wait times.

## Glossary

- **System**: The Stealth AaaS platform
- **Admin**: User with permissions to manage content, users, and institute-level settings
- **Professor**: User with permissions to create assessments and view student performance
- **Student**: User who takes assessments and receives auto-graded feedback
- **Assessment**: A set of MCQ questions generated from curriculum content
- **MCQ**: Multiple Choice Question with one correct answer and multiple distractors
- **RAG**: Retrieval-Augmented Generation - a technique combining document retrieval with LLM generation
- **Anthropic API**: Claude API used for MCQ generation
- **Document**: Source file (PDF, DOC, DOCX) uploaded by admins containing curriculum content
- **Syllabus**: The official curriculum framework for a subject/stream
- **Chunk**: A segment of text extracted from a document with page range information (start page to end page)
- **Page Number**: Reference identifier for specific location within a document
- **Table of Contents (TOC)**: Automatically generated hierarchical index of document content
- **Topic**: A section within a chapter (Subject → Book → Chapter → Topic → Sub-Topic)
- **Sub-Topic**: The finest granularity level in content hierarchy for MCQ generation
- **Page Range**: Start and end page numbers for a topic or sub-topic as printed on the document
- **Batch**: A cohort of students aligned to a particular class or subject (e.g., Accounts 7 Bookkeeping batch)
- **Institute**: An educational organization (coaching center or college)
- **Stream**: Academic specialization (Commerce, Arts, or Science)
- **Subject**: A course within a stream (e.g., Economics, Physics, History)
- **Book**: A textbook resource for a subject
- **Chapter**: A section within a book
- **Page-Aware Chunking**: Text extraction that preserves actual page number ranges for reference
- **Auto-Grading**: Automated evaluation of student responses against correct answers
- **Instant Feedback**: Immediate performance results provided to students after assessment completion

## Requirements

### Requirement 1: Document Content Upload and Processing

**User Story:** As an admin, I want to upload textbook documents (PDF, DOC, DOCX) to the system, so that I can establish the curriculum foundation for MCQ generation.

#### Acceptance Criteria

1. WHEN an admin uploads a document file, THE System SHALL validate the file format (PDF, DOC, DOCX) and size (max 50MB)
2. WHEN a valid document is uploaded, THE System SHALL extract text content with page number preservation
3. WHEN text extraction is complete, THE System SHALL store the extracted content with metadata (filename, upload date, admin ID, file type)
4. IF a document upload fails, THEN THE System SHALL return a descriptive error message and maintain system stability
5. WHEN a document is processed, THE System SHALL make it available for content organization within 30 seconds

### Requirement 2: Hierarchical Content Organization with Automatic TOC Generation

**User Story:** As an admin, I want to upload a book document and have the system automatically generate a table of contents (TOC) and organize content hierarchically, so that curriculum content is logically structured for assessment generation.

#### Acceptance Criteria

1. WHEN an admin uploads a book document, THE System SHALL automatically extract and generate a table of contents (TOC) in the backend
2. WHEN the TOC is generated, THE System SHALL organize content in the hierarchical format: Subject → Book → Chapter (pages x to y) → Topic (pages x to y) → Sub-Topic (pages x to y)
3. WHEN the hierarchy is created, THE System SHALL link each level to its parent with page number references preserved
4. WHEN the hierarchy is queried, THE System SHALL return the complete tree structure with all relationships and page references intact
5. WHEN a professor views the organized content, THE System SHALL display the hierarchical structure with page ranges for each level

### Requirement 3: Page-Aware Content Chunking and Linking

**User Story:** As a system, I want to intelligently chunk document content at topic and sub-topic levels using actual page numbers, so that generated MCQs reference specific textbook locations.

#### Acceptance Criteria

1. WHEN a document is uploaded, THE System SHALL automatically generate chunks at topic and/or sub-topic level
2. WHEN chunks are created, THE System SHALL use the actual start and end page numbers as printed on the document pages (not word count approximations)
3. WHEN chunks are stored, THE System SHALL maintain metadata including chunk ID, page range (start to end), source document, and hierarchy level
4. WHEN a topic or sub-topic is associated with chunks, THE System SHALL enable retrieval of all content for that topic/sub-topic based on page ranges
5. IF a chunk cannot be extracted from a document, THEN THE System SHALL log the error and continue processing remaining content
6. WHEN a professor generates MCQs for a topic or sub-topic, THE System SHALL retrieve the entire respective content chunk based on page ranges

### Requirement 4: AI-Powered MCQ Generation

**User Story:** As a professor, I want to generate sub-topic-specific MCQ assessments using AI, so that I can create curriculum-accurate questions in under 1 minute without manual effort.

#### Acceptance Criteria

1. WHEN a professor initiates MCQ generation for a sub-topic, THE System SHALL retrieve all associated PDF chunks with page numbers
2. WHEN chunks are retrieved, THE System SHALL send them to Anthropic API with generation parameters (number of questions, difficulty level)
3. WHEN Anthropic API generates MCQs, THE System SHALL validate each question has exactly one correct answer and 3-4 distractors
4. WHEN MCQs are generated, THE System SHALL store them with metadata (sub-topic ID, generation timestamp, difficulty level, source chunks, page references)
5. WHEN MCQ generation is requested, THE System SHALL complete the process within 1 minute
6. IF MCQ generation fails, THEN THE System SHALL return an error and allow the professor to retry

### Requirement 5: Assessment Creation and Configuration

**User Story:** As a professor, I want to create assessments by selecting sub-topics and configuring parameters, so that I can customize assessments for specific batches.

#### Acceptance Criteria

1. WHEN a professor creates an assessment, THE System SHALL allow selection of one or more sub-topics
2. WHEN sub-topics are selected, THE System SHALL retrieve all MCQs associated with those sub-topics
3. WHEN an assessment is configured, THE System SHALL allow setting parameters (time limit, passing score, shuffle questions)
4. WHEN an assessment is created, THE System SHALL assign it a unique ID and store creation metadata
5. WHEN an assessment is ready, THE System SHALL make it available for assignment to student batches

### Requirement 6: Assessment Assignment to Batches

**User Story:** As a professor, I want to assign assessments to student batches (cohorts aligned to a class or subject), so that I can distribute evaluations to specific groups of students.

#### Acceptance Criteria

1. WHEN a professor assigns an assessment to a batch, THE System SHALL validate that the batch exists and contains students
2. WHEN an assessment is assigned, THE System SHALL create assessment instances for each student in the batch
3. WHEN an assessment is assigned, THE System SHALL set an availability window (start date/time, end date/time)
4. WHEN students access their assessments, THE System SHALL verify they are in the assigned batch
5. WHEN a student views available assessments, THE System SHALL only display assessments that have been assigned to their batch (unassigned assessments will not be visible)

### Requirement 7: Student Assessment Interface

**User Story:** As a student, I want to take assessments with a clear interface, so that I can answer MCQs and submit my responses.

#### Acceptance Criteria

1. WHEN a student accesses an assigned assessment, THE System SHALL display all MCQs with clear question text and answer options
2. WHEN a student selects an answer, THE System SHALL record the selection without immediate feedback
3. WHEN a student navigates between questions, THE System SHALL preserve previously selected answers
4. WHEN a student submits the assessment, THE System SHALL validate that all questions have responses or allow submission with unanswered questions based on configuration
5. WHEN a student submits, THE System SHALL record the submission timestamp and lock the assessment from further changes

### Requirement 8: Auto-Grading and Instant Feedback

**User Story:** As a student, I want to receive immediate feedback on my assessment performance, so that I can understand my strengths and areas for improvement.

#### Acceptance Criteria

1. WHEN a student submits an assessment, THE System SHALL automatically grade all responses against correct answers
2. WHEN grading is complete, THE System SHALL calculate the total score and percentage
3. WHEN grading is complete, THE System SHALL display instant feedback including correct answers, student answers, and explanations
4. WHEN feedback is displayed, THE System SHALL show performance metrics (questions correct, questions incorrect, score percentage)
5. WHEN a student views feedback, THE System SHALL provide sub-topic-wise performance breakdown if multiple sub-topics were assessed

### Requirement 9: Real-Time Analytics Dashboard

**User Story:** As a professor, I want to view real-time analytics on student performance, so that I can track learning outcomes and identify struggling students.

#### Acceptance Criteria

1. WHEN a professor accesses the analytics dashboard, THE System SHALL display performance metrics at batch level (average score, completion rate, time taken)
2. WHEN a professor views batch analytics, THE System SHALL show individual student performance (score, time taken, questions attempted)
3. WHEN a professor views an assessment, THE System SHALL display question-wise analytics (percentage of students who answered correctly, common incorrect answers)
4. WHEN analytics are displayed, THE System SHALL update in real-time as students submit assessments
5. WHEN a professor filters analytics by date range or topic, THE System SHALL recalculate and display filtered results

### Requirement 10: Admin User Management

**User Story:** As an admin, I want to manage users and their roles, so that I can control access and permissions across the institute.

#### Acceptance Criteria

1. WHEN an admin creates a user, THE System SHALL assign a role (Admin, Professor, Student) and institute association
2. WHEN a user is created, THE System SHALL generate credentials or send an invitation link
3. WHEN an admin modifies user roles, THE System SHALL update permissions immediately
4. WHEN an admin deactivates a user, THE System SHALL prevent login and revoke access to assessments
5. WHEN an admin views users, THE System SHALL display user list with role, status, and last login information

### Requirement 11: Admin Content Management

**User Story:** As an admin, I want to manage institute-level content and settings, so that I can maintain data integrity and configure platform behavior.

#### Acceptance Criteria

1. WHEN an admin accesses content management, THE System SHALL display all subjects, books, chapters, and topics for the institute
2. WHEN an admin views content, THE System SHALL show associated PDFs and MCQs
3. WHEN an admin deletes content, THE System SHALL cascade delete child items and associated assessments (with confirmation)
4. WHEN an admin configures institute settings, THE System SHALL allow setting parameters (default time limits, passing scores, streams offered)
5. WHEN settings are updated, THE System SHALL apply them to new assessments created after the update

### Requirement 12: Authentication and Authorization

**User Story:** As a user, I want to securely log in to the system, so that I can access only the features and data appropriate for my role.

#### Acceptance Criteria

1. WHEN a user logs in with credentials, THE System SHALL validate credentials against stored records
2. WHEN credentials are valid, THE System SHALL create a session and issue an authentication token
3. WHEN a user accesses a resource, THE System SHALL verify the token and check role-based permissions
4. IF a user attempts to access unauthorized resources, THEN THE System SHALL deny access and log the attempt
5. WHEN a user logs out, THE System SHALL invalidate the session and token

### Requirement 13: Data Persistence and Retrieval

**User Story:** As a system, I want to reliably store and retrieve all platform data, so that information is preserved and accessible.

#### Acceptance Criteria

1. WHEN data is created (users, content, assessments, responses), THE System SHALL persist it to a database
2. WHEN data is queried, THE System SHALL retrieve it accurately and completely
3. WHEN relationships exist between data entities, THE System SHALL maintain referential integrity
4. IF a database operation fails, THEN THE System SHALL log the error and return an appropriate error response
5. WHEN data is deleted, THE System SHALL remove it permanently or mark it as archived based on data type

### Requirement 14: Error Handling and Resilience

**User Story:** As a user, I want the system to handle errors gracefully, so that I can understand what went wrong and recover.

#### Acceptance Criteria

1. WHEN an error occurs, THE System SHALL return a descriptive error message to the user
2. WHEN a transient error occurs (network timeout), THE System SHALL allow retry without data loss
3. WHEN a critical error occurs, THE System SHALL log it for debugging and maintain system stability
4. WHEN a user encounters an error, THE System SHALL provide guidance on next steps or contact support
5. WHEN the system recovers from an error, THE System SHALL resume normal operation without manual intervention

### Requirement 15: Performance and Scalability

**User Story:** As an institute, I want the system to handle multiple concurrent users and large datasets, so that performance remains acceptable during peak usage.

#### Acceptance Criteria

1. WHEN multiple students take assessments simultaneously, THE System SHALL handle concurrent requests without degradation
2. WHEN PDFs are large (up to 50MB), THE System SHALL process them without timeout or memory issues
3. WHEN analytics queries are executed, THE System SHALL return results within 2 seconds for typical datasets
4. WHEN the system scales, THE System SHALL maintain response times below 500ms for typical operations
5. WHEN load increases, THE System SHALL scale resources automatically or alert administrators

