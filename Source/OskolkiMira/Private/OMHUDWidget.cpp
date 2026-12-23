#include "OMHUDWidget.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/Border.h"
#include "Components/HorizontalBox.h"
#include "Components/HorizontalBoxSlot.h"
#include "Components/TextBlock.h"
#include "Blueprint/WidgetTree.h"

void UOMHUDWidget::NativeConstruct()
{
    Super::NativeConstruct();
    UCanvasPanel* Canvas = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("HUDCanvas"));
    WidgetTree->RootWidget = Canvas;

    UBorder* Bar = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("TopResourceBar"));
    Bar->SetBrushColor(FLinearColor(0.018f, 0.045f, 0.065f, 0.82f));
    Bar->SetPadding(FMargin(18.f, 9.f));
    Canvas->AddChild(Bar);
    if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(Bar->Slot))
    {
        Slot->SetAnchors(FAnchors(0.5f, 0.f, 0.5f, 0.f));
        Slot->SetAlignment(FVector2D(0.5f, 0.f));
        Slot->SetPosition(FVector2D(0.f, 18.f));
        Slot->SetAutoSize(true);
    }

    UHorizontalBox* Row = WidgetTree->ConstructWidget<UHorizontalBox>(UHorizontalBox::StaticClass(), TEXT("Resources"));
    Bar->SetContent(Row);
    ResourceText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("ResourceValues"));
    ResourceText->SetColorAndOpacity(FSlateColor(FLinearColor(0.88f, 0.94f, 0.93f)));
    ResourceText->SetFont(FSlateFontInfo(FName("Roboto"), 19));
    ResourceText->SetText(FText::FromString(TEXT("🪵 0     🪨 0     🌾 0     ◆ 0     👥 0")));
    Row->AddChild(ResourceText);
}

void UOMHUDWidget::SetResources(int32 Wood, int32 Stone, int32 Food, int32 Crystals, int32 Population)
{
    if (!ResourceText) return;
    const FString Values = FString::Printf(TEXT("ДЕРЕВО  %d     КАМЕНЬ  %d     ЕДА  %d     КРИСТАЛЛЫ  %d     ЖИТЕЛИ  %d"),
        Wood, Stone, Food, Crystals, Population);
    ResourceText->SetText(FText::FromString(Values));
}