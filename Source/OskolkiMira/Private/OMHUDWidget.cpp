#include "OMHUDWidget.h"
#include "OMPlayerController.h"
#include "OMBuilding.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/Border.h"
#include "Components/HorizontalBox.h"
#include "Components/HorizontalBoxSlot.h"
#include "Components/TextBlock.h"
#include "Components/Button.h"
#include "Blueprint/WidgetTree.h"

namespace
{
    UButton* AddActionButton(UWidgetTree* Tree, UHorizontalBox* Row, const TCHAR* Label)
    {
        UButton* Button = Tree->ConstructWidget<UButton>(UButton::StaticClass());
        UTextBlock* Text = Tree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
        Text->SetText(FText::FromString(Label));
        Text->SetColorAndOpacity(FSlateColor(FLinearColor(0.92f, 0.96f, 0.94f)));
        Text->SetFont(FSlateFontInfo(FName("Roboto"), 16));
        Button->SetContent(Text);
        Button->SetBackgroundColor(FLinearColor(0.08f, 0.19f, 0.22f, 0.96f));
        if (UHorizontalBoxSlot* Slot = Row->AddChildToHorizontalBox(Button))
        {
            Slot->SetPadding(FMargin(4.f, 3.f));
        }
        return Button;
    }
}

void UOMHUDWidget::NativeConstruct()
{
    Super::NativeConstruct();
    UCanvasPanel* Canvas = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("HUDCanvas"));
    WidgetTree->RootWidget = Canvas;

    UBorder* TopBar = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("TopResourceBar"));
    TopBar->SetBrushColor(FLinearColor(0.018f, 0.045f, 0.065f, 0.82f));
    TopBar->SetPadding(FMargin(14.f, 7.f));
    Canvas->AddChild(TopBar);
    if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(TopBar->Slot))
    {
        Slot->SetAnchors(FAnchors(0.5f, 0.f, 0.5f, 0.f));
        Slot->SetAlignment(FVector2D(0.5f, 0.f));
        Slot->SetPosition(FVector2D(0.f, 12.f));
        Slot->SetAutoSize(true);
    }

    UHorizontalBox* ResourceRow = WidgetTree->ConstructWidget<UHorizontalBox>(UHorizontalBox::StaticClass(), TEXT("Resources"));
    TopBar->SetContent(ResourceRow);
    ResourceText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("ResourceValues"));
    ResourceText->SetColorAndOpacity(FSlateColor(FLinearColor(0.88f, 0.94f, 0.93f)));
    ResourceText->SetFont(FSlateFontInfo(FName("Roboto"), 16));
    ResourceText->SetText(FText::FromString(TEXT("ДЕРЕВО 24   КАМЕНЬ 0   ЕДА 24   КРИСТАЛЛЫ 0   ЖИТЕЛИ 3")));
    ResourceRow->AddChild(ResourceText);

    UBorder* BuildBar = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("BuildBar"));
    BuildBar->SetBrushColor(FLinearColor(0.018f, 0.045f, 0.065f, 0.88f));
    BuildBar->SetPadding(FMargin(8.f, 6.f));
    Canvas->AddChild(BuildBar);
    if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(BuildBar->Slot))
    {
        Slot->SetAnchors(FAnchors(0.5f, 1.f, 0.5f, 1.f));
        Slot->SetAlignment(FVector2D(0.5f, 1.f));
        Slot->SetPosition(FVector2D(0.f, -14.f));
        Slot->SetAutoSize(true);
    }

    UHorizontalBox* Actions = WidgetTree->ConstructWidget<UHorizontalBox>(UHorizontalBox::StaticClass(), TEXT("BuildActions"));
    BuildBar->SetContent(Actions);
    UButton* Sawmill = AddActionButton(WidgetTree, Actions, TEXT("Лесопилка"));
    UButton* Quarry = AddActionButton(WidgetTree, Actions, TEXT("Карьер"));
    UButton* Farm = AddActionButton(WidgetTree, Actions, TEXT("Ферма"));
    UButton* Rotate = AddActionButton(WidgetTree, Actions, TEXT("↻"));
    UButton* Confirm = AddActionButton(WidgetTree, Actions, TEXT("Построить"));
    UButton* Cancel = AddActionButton(WidgetTree, Actions, TEXT("Отмена"));
    Sawmill->OnClicked.AddDynamic(this, &UOMHUDWidget::OnSawmillClicked);
    Quarry->OnClicked.AddDynamic(this, &UOMHUDWidget::OnQuarryClicked);
    Farm->OnClicked.AddDynamic(this, &UOMHUDWidget::OnFarmClicked);
    Rotate->OnClicked.AddDynamic(this, &UOMHUDWidget::OnRotateClicked);
    Confirm->OnClicked.AddDynamic(this, &UOMHUDWidget::OnConfirmClicked);
    Cancel->OnClicked.AddDynamic(this, &UOMHUDWidget::OnCancelClicked);
}

void UOMHUDWidget::SetResources(int32 Wood, int32 Stone, int32 Food, int32 Crystals, int32 Population)
{
    if (!ResourceText) return;
    const FString Values = FString::Printf(TEXT("ДЕРЕВО %d   КАМЕНЬ %d   ЕДА %d   КРИСТАЛЛЫ %d   ЖИТЕЛИ %d"),
        Wood, Stone, Food, Crystals, Population);
    ResourceText->SetText(FText::FromString(Values));
}

void UOMHUDWidget::OnSawmillClicked()
{
    if (AOMPlayerController* PC = Cast<AOMPlayerController>(GetOwningPlayer()))
        PC->BeginBuildingPlacementByType(EOMBuildingType::Sawmill);
}
void UOMHUDWidget::OnQuarryClicked()
{
    if (AOMPlayerController* PC = Cast<AOMPlayerController>(GetOwningPlayer()))
        PC->BeginBuildingPlacementByType(EOMBuildingType::Quarry);
}
void UOMHUDWidget::OnFarmClicked()
{
    if (AOMPlayerController* PC = Cast<AOMPlayerController>(GetOwningPlayer()))
        PC->BeginBuildingPlacementByType(EOMBuildingType::Farm);
}
void UOMHUDWidget::OnRotateClicked()
{
    if (AOMPlayerController* PC = Cast<AOMPlayerController>(GetOwningPlayer()))
        PC->RotatePlacement(15.f);
}
void UOMHUDWidget::OnConfirmClicked()
{
    if (AOMPlayerController* PC = Cast<AOMPlayerController>(GetOwningPlayer()))
        PC->ConfirmBuildingPlacement();
}
void UOMHUDWidget::OnCancelClicked()
{
    if (AOMPlayerController* PC = Cast<AOMPlayerController>(GetOwningPlayer()))
        PC->CancelBuildingPlacement();
}