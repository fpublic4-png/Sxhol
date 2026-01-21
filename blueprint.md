# SaiLearn App Blueprint

## Overview

SaiLearn is a comprehensive, multi-school educational application designed to streamline interactions between students, teachers, and administrators. The app provides role-based access to a suite of tools for managing schedules, assignments, grades, and communication, all within a secure and intuitive interface, with data isolated for each school.

## Style and Design

The application follows a clean and modern design aesthetic, with a user-friendly interface that prioritizes clarity and ease of use. Key design elements include:

*   **Color Scheme:** A professional and visually appealing palette with a primary color of green, creating a consistent and branded look.
*   **Typography:** Clear and legible fonts to ensure readability across all devices.
*   **Layout:** A responsive and adaptive layout that provides a seamless experience on both mobile and web platforms.
*   **Animated Navigation:** An interactive bottom navigation bar where the selected item animates with a subtle scaling effect, and all labels are persistently visible for enhanced clarity.

## Features

### Implemented

*   **Multi-School Architecture:** The application is built to support multiple schools, each with its own isolated data for students, teachers, and administrators.
    *   **School Selection:** On first launch, users are directed to a school selection page to choose their institution. This selection is saved for future sessions.
    *   **Scoped Data Access:** All data, including user information, notifications, and academic materials, is strictly scoped by a `schoolId`, ensuring complete data privacy between different schools.
*   **Role-Based Authentication:** Secure login for students, teachers, and administrators, ensuring that users can only access features relevant to their role within their selected school.
*   **Automatic Persistent Login:** The app automatically remembers any user who successfully logs in, allowing them to stay logged in across sessions for a more convenient and seamless experience.
*   **Cross-Platform Compatibility:** A single codebase that runs on both Android and web, providing a consistent experience for all users.
*   **Redesigned Student Dashboard:** A brand new, modern dashboard for students with a dynamic welcome message, attendance and progress tracking, and an animated bottom navigation bar.
*   **Role-Specific Dashboards:** Dashboards for Teachers and Admins have been updated to fetch and display data based on the selected school.
*   **School-Specific Notifications:** The notification system is now fully integrated with the multi-school architecture. Students and teachers only receive notifications relevant to their specific school, class, and section.
*   **Admin - School Management:** A new section in the Admin Panel allows authorized administrators to add, view, and delete schools from the system.
*   **Student Profile Page:** A dedicated page where students can view their personal and guardian information, upload a profile picture, and log out of the application.
*   **Advanced Notification Pop-up:** A pop-up dialog that appears when the notification bell is clicked, with separate tabs for "Notifications" and "Homework." It fetches and displays messages from Firestore, filtered by school.
*   **Chapter Details Page:** A redesigned page that displays lectures, notes, and practice questions for a selected chapter, featuring a custom-styled tab bar and visually appealing content lists.
*   **Detailed Attendance Report:** An expandable card on the student dashboard that displays a comprehensive attendance report. It includes statistics for total, present, absent, and leave days, along with a calendar view where dates are color-coded based on the student's attendance status, fetched directly from Firestore.

### Current Plan

With the foundational multi-school architecture in place, the next steps will focus on refining the user experience within this new structure and continuing to build out features for all roles. This includes enhancing assignment submission, grading, and content management, ensuring all functionalities work seamlessly within the school-specific context.
