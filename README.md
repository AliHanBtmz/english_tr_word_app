
[![Download for Android](https://img.shields.io/badge/Download-Android_APK-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/AliHanBtmz/english_tr_word_app/releases/tag/v1.0.0)
# English Word Learning App 🇬🇧🇹🇷

A powerful Flutter application designed to help you learn English vocabulary effectively using the power of AI.

## 🌟 Features

*   **AI-Powered Translations**: Automatically translates added words and provides context using Google Gemini.
*   **Comprehensive Examples**: Generates example sentences for all CEFR levels (A1-C2) to help you understand usage in different contexts.
*   **Interactive Chat**: Practice your new vocabulary by chatting with an AI tutor directly within the app.
*   **Smart Organization**: 
    *   **Swipe Gestures**: 
        *   **Swipe Right (Green)**: Mark as "Learned" (Moves to bottom of list).
        *   **Swipe Left (Red)**: Mark as "Review Needed" (Moves to top of list).
    *   **Selection Mode**: Easily select and manage multiple words.
    *   **Priority Management**: Organize your learning list effectively.
*   **Beautiful UI**: Modern, clean interface with a custom Teal theme.
*   **Dark Mode Support**: Fully integrated dark theme for comfortable night-time study.
*   **Offline Capable**: Your words and history are stored locally using SQLite.

## 📸 Screenshots

_Add your screenshots to a `screenshots` folder in the root directory._

| Home Screen (Light) | Home Screen (Dark) | Word Translate|
|:-------------------:|:------------------:|:---------------------:|
| ![Home Light](images/light_main.jpeg) | ![Home Dark](images/dark_main.jpeg) |![Word Translate](images/translate.jpeg)|

| Learned Word | Practice Word  | Word Sentence Examples |
|:------------:|:----------------:|:----------------:|
| ![Learned](images/bottom_list.jpeg) | ![Chat](images/top_list.jpeg) |![Examples](images/example_sentence.jpeg) |

| Add Word Card | Delete Word Card | AI Chat Screen|
|:-----------------:|:--------------:|:--------------:|
| ![Adding](images/add.jpeg) | ![Delete](images/delete.jpeg) |![Chat](images/chat.jpeg)|

## 🚀 Getting Started

### Prerequisites
*   Flutter SDK
*   A [Google Gemini API Key](https://aistudio.google.com/app/apikey)

### Installation

1.  **Clone the repository**
    ```bash
    git clone https://github.com/AliHanBtmz/english_tr_word_app.git
    ```

2.  **Install dependencies**
    ```bash
    flutter pub get
    ```

3.  **Run the app**
    ```bash
    flutter run
    ```

4.  **Configure API Key**
    *   Open the app and go to **Settings** (via the 3-dot menu).
    *   Enter your Gemini API Key to enable AI features.

## 🛠️ Tech Stack

*   **Framework**: Flutter
*   **Language**: Dart
*   **AI Integration**: Google Gemini (`google_generative_ai`)
*   **Database**: SQLite (`sqflite`)
*   **Local Storage**: `shared_preferences` & `flutter_secure_storage`
*   **Architecture**: Clean Architecture principles with separated Data, Domain, and Presentation layers.

---
