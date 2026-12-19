import unittest
from backend.env_calibration import analyse, percentile


class EnvCalibrationTests(unittest.TestCase):
    def test_separated_rest_and_active_ranges_produce_candidates(self):
        rest = [100 + (i % 10) for i in range(100)]
        active = [700 + (i % 20) for i in range(100)]
        result = analyse(rest, active)
        self.assertTrue(result["separated"])
        self.assertGreater(result["candidate_activation_threshold"], result["candidate_release_threshold"])
        self.assertGreater(result["candidate_release_threshold"], result["rest_p95"])

    def test_overlapping_ranges_never_produce_thresholds(self):
        rest = [100 + (i % 100) for i in range(100)]
        active = [150 + (i % 100) for i in range(100)]
        result = analyse(rest, active)
        self.assertFalse(result["separated"])
        self.assertIsNone(result["candidate_activation_threshold"])
        self.assertIsNone(result["candidate_release_threshold"])

    def test_percentile_uses_nearest_rank(self):
        self.assertEqual(percentile([1, 2, 3, 4, 5], 95), 5)


if __name__ == "__main__":
    unittest.main()
