#include "editoriginaldialog.h"

#include <KMessageWidget>

#include <QCoreApplication>
#include <QDialog>
#include <QDialogButtonBox>
#include <QDir>
#include <QFileInfo>
#include <QFormLayout>
#include <QLabel>
#include <QLineEdit>
#include <QPushButton>
#include <QVBoxLayout>

namespace itsova
{

namespace
{

class EditOriginalText
{
    Q_DECLARE_TR_FUNCTIONS(EditOriginalDialog)
};

} // namespace

QString suggestEditedPath(const QString &originalPath, const QString &extension)
{
    const QFileInfo info(originalPath);
    const QDir dir = info.absoluteDir();
    const QString stem = info.completeBaseName() + QStringLiteral("_edited");
    QString candidate = dir.filePath(stem + QLatin1Char('.') + extension);
    for (int n = 2; QFileInfo::exists(candidate); ++n) {
        candidate = dir.filePath(stem + QStringLiteral("-%1.").arg(n) + extension);
    }
    return candidate;
}

QString editOriginalRedactionWarning(bool editRedacts)
{
    return editRedacts ? EditOriginalText::tr("The original is not redacted: it still shows everything you covered. "
                                              "Delete it unless you need it.")
                       : QString();
}

EditOriginalChoice askEditOriginal(QWidget *parent, const QString &originalPath, const QString &suggestedPath,
                                   bool editRedacts)
{
    QDialog dialog(parent);
    dialog.setWindowTitle(EditOriginalText::tr("Save Edit"));
    auto *layout = new QVBoxLayout(&dialog);
    auto *intro = new QLabel(EditOriginalText::tr("What should happen to the original “%1”?").arg(QFileInfo(originalPath).fileName()),
                             &dialog);
    intro->setWordWrap(true);
    layout->addWidget(intro);
    if (editRedacts) {
        auto *warning = new KMessageWidget(editOriginalRedactionWarning(true), &dialog);
        warning->setMessageType(KMessageWidget::Warning);
        warning->setCloseButtonVisible(false);
        warning->setWordWrap(true);
        layout->addWidget(warning);
    }

    auto *form = new QFormLayout;
    auto *name = new QLineEdit(QFileInfo(suggestedPath).fileName(), &dialog);
    name->setToolTip(EditOriginalText::tr("Name of the new file, in the same folder as the original"));
    form->addRow(EditOriginalText::tr("New file name:"), name);
    layout->addLayout(form);

    auto *buttons = new QDialogButtonBox(&dialog);
    QPushButton *saveNew = buttons->addButton(EditOriginalText::tr("Save as New File"), QDialogButtonBox::AcceptRole);
    QPushButton *overwrite = buttons->addButton(EditOriginalText::tr("Overwrite Original"), QDialogButtonBox::DestructiveRole);
    QPushButton *replace = buttons->addButton(EditOriginalText::tr("Delete Original, Save New"), QDialogButtonBox::DestructiveRole);
    QPushButton *cancel = buttons->addButton(QDialogButtonBox::Cancel);
    cancel->setToolTip(EditOriginalText::tr("Keep the original and do not save the edit yet"));
    saveNew->setDefault(true);
    layout->addWidget(buttons);

    EditOriginalAction action = EditOriginalAction::Keep;
    const auto pick = [&dialog, &action](EditOriginalAction chosen) {
        action = chosen;
        dialog.accept();
    };
    QObject::connect(saveNew, &QPushButton::clicked, &dialog, [&pick] { pick(EditOriginalAction::SaveNew); });
    QObject::connect(overwrite, &QPushButton::clicked, &dialog, [&pick] { pick(EditOriginalAction::Overwrite); });
    QObject::connect(replace, &QPushButton::clicked, &dialog,
                     [&pick] { pick(EditOriginalAction::ReplaceWithNew); });
    QObject::connect(cancel, &QPushButton::clicked, &dialog, &QDialog::reject);
    const auto updateEnabled = [name, saveNew, replace] {
        const QString trimmed = name->text().trimmed();
        const bool valid = !trimmed.isEmpty() && !trimmed.contains(QLatin1Char('/'));
        saveNew->setEnabled(valid);
        replace->setEnabled(valid);
    };
    QObject::connect(name, &QLineEdit::textChanged, &dialog, updateEnabled);
    updateEnabled();

    saveNew->setFocus();
    if (dialog.exec() != QDialog::Accepted) {
        return {};
    }
    EditOriginalChoice choice;
    choice.action = action;
    if (action == EditOriginalAction::SaveNew || action == EditOriginalAction::ReplaceWithNew) {
        choice.newPath = QFileInfo(originalPath).absoluteDir().filePath(name->text().trimmed());
    }
    return choice;
}

} // namespace itsova
