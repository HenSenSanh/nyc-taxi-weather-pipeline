from batch_pipeline import get_pipeline_name


def test_smoke_import() -> None:
    result = get_pipeline_name()
    assert result == "batch-pipeline"
