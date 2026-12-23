#include "OMPlayerController.h"
#include "OMCameraPawn.h"
#include "OMBuilding.h"
#include "OMHUDWidget.h"
#include "Engine/World.h"
#include "DrawDebugHelpers.h"

AOMPlayerController::AOMPlayerController()
{
    bShowMouseCursor = true;
    bEnableTouchEvents = true;
    bEnableClickEvents = true;
    DefaultMouseCursor = EMouseCursor::Default;
}

void AOMPlayerController::BeginPlay()
{
    Super::BeginPlay();
    CameraPawn = Cast<AOMCameraPawn>(GetPawn());
    FInputModeGameAndUI Mode;
    Mode.SetHideCursorDuringCapture(false);
    SetInputMode(Mode);
    HUDWidget = CreateWidget<UOMHUDWidget>(this, UOMHUDWidget::StaticClass());
    if (HUDWidget) HUDWidget->AddToViewport(20);
}

void AOMPlayerController::SetupInputComponent()
{
    Super::SetupInputComponent();
    InputComponent->BindTouch(IE_Pressed, this, &AOMPlayerController::HandleTouchPressed);
    InputComponent->BindTouch(IE_Released, this, &AOMPlayerController::HandleTouchReleased);
    InputComponent->BindTouch(IE_Repeat, this, &AOMPlayerController::HandleTouchMoved);
}

void AOMPlayerController::PlayerTick(float DeltaSeconds)
{
    Super::PlayerTick(DeltaSeconds);
    if (PlacementPreview) UpdatePlacementPreview();
}

void AOMPlayerController::HandleTouchPressed(const ETouchIndex::Type Finger, const FVector Location)
{
    const int32 Index = static_cast<int32>(Finger);
    if (Index > 1) return;
    bFingerDown[Index] = true;
    TouchPositions[Index] = FVector2D(Location.X, Location.Y);
    bGestureMoved = false;
    if (PlacementPreview && !(bFingerDown[0] && bFingerDown[1])) UpdatePlacementPreview();
    if (bFingerDown[0] && bFingerDown[1])
    {
        LastPinchDistance = FVector2D::Distance(TouchPositions[0], TouchPositions[1]);
        LastMidpoint = (TouchPositions[0] + TouchPositions[1]) * 0.5f;
    }
}

void AOMPlayerController::HandleTouchMoved(const ETouchIndex::Type Finger, const FVector Location)
{
    const int32 Index = static_cast<int32>(Finger);
    if (Index > 1 || !bFingerDown[Index]) return;
    const FVector2D Previous = TouchPositions[Index];
    TouchPositions[Index] = FVector2D(Location.X, Location.Y);
    const FVector2D Delta = TouchPositions[Index] - Previous;
    if (Delta.Size() > 2.f) bGestureMoved = true;

    if (bFingerDown[0] && bFingerDown[1] && CameraPawn)
    {
        const float Distance = FVector2D::Distance(TouchPositions[0], TouchPositions[1]);
        const FVector2D Midpoint = (TouchPositions[0] + TouchPositions[1]) * 0.5f;
        if (LastPinchDistance > 1.f) CameraPawn->ZoomCamera((LastPinchDistance - Distance) * 1.5f);
        CameraPawn->OrbitCamera(Midpoint - LastMidpoint);
        LastPinchDistance = Distance;
        LastMidpoint = Midpoint;
    }
    else if (CameraPawn && !PlacementPreview)
    {
        CameraPawn->PanCamera(Delta);
    }
    if (PlacementPreview) UpdatePlacementPreview();
}

void AOMPlayerController::HandleTouchReleased(const ETouchIndex::Type Finger, const FVector Location)
{
    const int32 Index = static_cast<int32>(Finger);
    if (Index <= 1) bFingerDown[Index] = false;
    if (!bFingerDown[0] && !bFingerDown[1])
    {
        LastPinchDistance = 0.f;
        if (PlacementPreview) UpdatePlacementPreview();
    }
}

void AOMPlayerController::BeginBuildingPlacement(TSubclassOf<AOMBuilding> BuildingClass)
{
    CancelBuildingPlacement();
    if (!BuildingClass) return;
    ActiveBuildingClass = BuildingClass;
    FActorSpawnParameters Params;
    Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
    PlacementPreview = GetWorld()->SpawnActor<AOMBuilding>(BuildingClass, FVector(0,0,100), FRotator::ZeroRotator, Params);
    if (PlacementPreview)
    {
        PlacementPreview->bIsPreview = true;
        PlacementPreview->SetActorScale3D(FVector(1.f));
        UpdatePlacementPreview();
    }
}

void AOMPlayerController::BeginBuildingPlacementByType(EOMBuildingType BuildingType)
{
    BeginBuildingPlacement(AOMBuilding::StaticClass());
    if (!PlacementPreview) return;

    PlacementPreview->BuildingType = BuildingType;
    switch (BuildingType)
    {
        case EOMBuildingType::Sawmill:
            PlacementPreview->ProductionAmount = 2;
            PlacementPreview->ProductionInterval = 8.f;
            PlacementPreview->StorageCapacity = 60;
            break;
        case EOMBuildingType::Quarry:
            PlacementPreview->ProductionAmount = 1;
            PlacementPreview->ProductionInterval = 12.f;
            PlacementPreview->StorageCapacity = 45;
            break;
        case EOMBuildingType::Farm:
            PlacementPreview->ProductionAmount = 3;
            PlacementPreview->ProductionInterval = 10.f;
            PlacementPreview->StorageCapacity = 75;
            break;
        default:
            break;
    }
}

void AOMPlayerController::UpdatePlacementPreview()
{
    if (!PlacementPreview) return;
    FVector WorldOrigin, WorldDirection;
    FHitResult Hit;
    bool bHit = GetHitResultUnderFinger(ETouchIndex::Touch1, ECC_Visibility, false, Hit);
    if (!bHit)
    {
        if (!DeprojectMousePositionToWorld(WorldOrigin, WorldDirection)) return;
    }
    else
    {
        WorldOrigin = Hit.TraceStart;
        WorldDirection = (Hit.TraceEnd - Hit.TraceStart).GetSafeNormal();
    }
    const FVector End = WorldOrigin + WorldDirection * 10000.f;
    FCollisionQueryParams Params;
    Params.AddIgnoredActor(PlacementPreview);
    bHit = GetWorld()->LineTraceSingleByChannel(Hit, WorldOrigin, End, ECC_Visibility, Params);
    if (bHit)
    {
        FVector Position = Hit.ImpactPoint;
        Position.Z += 65.f;
        PlacementPreview->SetActorLocation(Position);
        TArray<FOverlapResult> Overlaps;
        const FCollisionShape Shape = FCollisionShape::MakeBox(FVector(110.f, 110.f, 70.f));
        FCollisionQueryParams OverlapParams;
        OverlapParams.AddIgnoredActor(PlacementPreview);
        GetWorld()->OverlapMultiByChannel(Overlaps, Position, FQuat::Identity, ECC_WorldStatic, Shape, OverlapParams);
        bPlacementValid = true;
        for (const FOverlapResult& Overlap : Overlaps)
        {
            if (Overlap.GetActor() && Overlap.GetActor()->ActorHasTag(FName(TEXT("PlacedBuilding"))))
            {
                bPlacementValid = false;
                break;
            }
        }
        PlacementPreview->SetPreviewValidity(bPlacementValid);
    }
    else
    {
        bPlacementValid = false;
        PlacementPreview->SetPreviewValidity(false);
    }
}

void AOMPlayerController::RotatePlacement(float Degrees)
{
    if (PlacementPreview) PlacementPreview->AddActorLocalRotation(FRotator(0.f, Degrees, 0.f));
}

void AOMPlayerController::ConfirmBuildingPlacement()
{
    if (!PlacementPreview || !bPlacementValid) return;
    PlacementPreview->ConfirmPlacement();
    PlacementPreview = nullptr;
    ActiveBuildingClass = nullptr;
}

void AOMPlayerController::CancelBuildingPlacement()
{
    if (PlacementPreview) PlacementPreview->Destroy();
    PlacementPreview = nullptr;
    ActiveBuildingClass = nullptr;
}

void AOMPlayerController::UpdateResourceHUD(int32 Wood, int32 Stone, int32 Food, int32 Crystals, int32 Population)
{
    if (HUDWidget) HUDWidget->SetResources(Wood, Stone, Food, Crystals, Population);
}