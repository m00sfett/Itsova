#pragma once

#include <QString>

class QWidget;

namespace itsova
{

// What happens to the original file when an edit is saved (#166).
enum class EditOriginalAction {
    Keep, // dialog closed: nothing is saved, the original stays
    Overwrite, // the edit replaces the original file
    SaveNew, // the edit is saved as a new file, the original stays
    ReplaceWithNew, // the edit is saved as a new file and the original is deleted
};

struct EditOriginalChoice
{
    EditOriginalAction action = EditOriginalAction::Keep;
    QString newPath; // absolute; set for SaveNew and ReplaceWithNew
};

// "<dir>/<stem>_edited.<extension>" next to originalPath, with "-2", "-3", ... when the name is
// taken. extension without the dot.
[[nodiscard]] QString suggestEditedPath(const QString &originalPath, const QString &extension);

// Asks what to do with originalPath. "Save as new file" has the default focus; the name can be
// changed and stays in the original's folder. Escape and closing keep everything. editRedacts:
// the edit hides content, so the dialog warns that the original still shows it (#175).
[[nodiscard]] EditOriginalChoice askEditOriginal(QWidget *parent, const QString &originalPath,
                                                 const QString &suggestedPath, bool editRedacts = false);
// The warning the dialog shows for a redacting edit; empty otherwise.
[[nodiscard]] QString editOriginalRedactionWarning(bool editRedacts);

} // namespace itsova
