#include "OMGameMode.h"
#include "OMCameraPawn.h"
#include "OMPlayerController.h"
#include "OMWorldGenerator.h"
#include "OMBuilding.h"
#include "EngineUtils.h"
#include "OMPlayerController.h"
#include "Engine/World.h"

AOMGameMode::AOMGameMode()
{
    PrimaryActorTick.bCanEverTick = true;
    DefaultPawnClass = AOMCameraPawn::StaticClass();
    PlayerControllerClass = AOMPlayerController::StaticClass();
}

void AOMGameMode::BeginPlay()
{
    Super::BeginPlay();
    if (GetWorld())
    {
        GetWorld()->SpawnActor<AOMWorldGenerator>(AOMWorldGenerator::StaticClass(), FVector::ZeroVector, FRotator::ZeroRotator);
    }
}

void AOMGameMode::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    EconomyAccumulator += DeltaSeconds;
    if (EconomyAccumulator < 1.f) return;
    EconomyAccumulator = 0.f;

    for (TActorIterator<AOMBuilding> It(GetWorld()); It; ++It)
    {
        AOMBuilding* Building = *It;
        if (!Building || Building->StoredOutput <= 0) continue;
        const int32 Produced = Building->StoredOutput;
        Building->StoredOutput = 0;
        if (Building->BuildingType == EOMBuildingType::Sawmill) Wood = FMath::Min(9999, Wood + Produced);
        else if (Building->BuildingType == EOMBuildingType::Quarry) Stone = FMath::Min(9999, Stone + Produced);
        else if (Building->BuildingType == EOMBuildingType::Farm) Food = FMath::Min(9999, Food + Produced);
    }

    for (FConstPlayerControllerIterator It = GetWorld()->GetPlayerControllerIterator(); It; ++It)
    {
        if (AOMPlayerController* PC = Cast<AOMPlayerController>(It->Get()))
        {
            PC->UpdateResourceHUD(Wood, Stone, Food, Crystals, Population);
        }
    }
}
