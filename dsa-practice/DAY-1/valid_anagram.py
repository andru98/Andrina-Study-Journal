"""
LeetCode 242. Valid Anagram (Easy)
https://leetcode.com/problems/valid-anagram/

Given two strings `s` and `t`, return True if `t` is an anagram of `s`
(same letters, same counts, any order), and False otherwise.

Approaches (n = len(s), k = size of the alphabet):

    1. Brute force      O(n^2)       time   O(n) space
    2. Sorting          O(n log n)   time   O(n) space
    3. Hash map count   O(n)         time   O(k) space   <- best general answer
    4. collections.Counter  O(n)     time   O(k) space   (same idea, built in)
    5. Fixed 26 array   O(n)         time   O(1) space   (lowercase letters only)

Follow-up from the problem: what if the input has Unicode characters?
Approaches 3 and 4 still work as is, because a dict can use any character as
a key. Approach 5 doesn't, since it assumes only 26 lowercase letters.

Run this file directly to check every approach against a few test cases.
"""

from collections import Counter


class Solution:

    # ------------------------------------------------------------------
    # Approach 1: Brute force
    # For every character in s, find a match in t and cross it off.
    # If a character has no match left, they can't be anagrams.
    #
    # Time:  O(n^2). Each `in` check and each `remove` scans the list.
    # Space: O(n). We need a mutable copy of t.
    # ------------------------------------------------------------------
    def isAnagramBruteForce(self, s: str, t: str) -> bool:
        if len(s) != len(t):
            return False

        remaining = list(t)

        for ch in s:
            if ch in remaining:
                remaining.remove(ch)  # removes only the first match
            else:
                return False

        return True

    # ------------------------------------------------------------------
    # Approach 2: Sorting
    # Anagrams become the exact same string once sorted.
    #
    # Time:  O(n log n), dominated by the sort.
    # Space: O(n). sorted() builds a new list for each string.
    # ------------------------------------------------------------------
    def isAnagramSorting(self, s: str, t: str) -> bool:
        return sorted(s) == sorted(t)

    # ------------------------------------------------------------------
    # Approach 3: Hash map count
    # Count the letters in s, then walk through t and spend them down.
    # If t uses a letter that isn't there (or is used up), return False.
    # Since the lengths match, if nothing ever goes missing, every count
    # ends at exactly zero, so no final check is needed.
    #
    # Time:  O(n), two passes.
    # Space: O(k), one entry per distinct character (at most 26 here).
    # ------------------------------------------------------------------
    def isAnagramHashMap(self, s: str, t: str) -> bool:
        if len(s) != len(t):
            return False

        count = {}

        for ch in s:
            count[ch] = count.get(ch, 0) + 1

        for ch in t:
            if count.get(ch, 0) == 0:
                return False
            count[ch] -= 1

        return True

    # ------------------------------------------------------------------
    # Approach 4: collections.Counter
    # Same idea as the hash map, but Python builds the counts for us and
    # compares the two dictionaries directly.
    #
    # Time:  O(n)
    # Space: O(k)
    # ------------------------------------------------------------------
    def isAnagramCounter(self, s: str, t: str) -> bool:
        return Counter(s) == Counter(t)

    # ------------------------------------------------------------------
    # Approach 5: Fixed size array of 26
    # The constraints say lowercase English letters only, so we can swap
    # the dict for a list of 26 counters. +1 for s, -1 for t, and every
    # slot must end at zero.
    #
    # Time:  O(n)
    # Space: O(1). The array is always size 26, no matter how long the
    #        strings are.
    # ------------------------------------------------------------------
    def isAnagramArray(self, s: str, t: str) -> bool:
        if len(s) != len(t):
            return False

        counts = [0] * 26

        for a, b in zip(s, t):
            counts[ord(a) - ord("a")] += 1
            counts[ord(b) - ord("a")] -= 1

        return all(c == 0 for c in counts)


def run_tests() -> None:
    sol = Solution()
    approaches = [
        ("brute force", sol.isAnagramBruteForce),
        ("sorting", sol.isAnagramSorting),
        ("hash map", sol.isAnagramHashMap),
        ("counter", sol.isAnagramCounter),
        ("array of 26", sol.isAnagramArray),
    ]

    # (s, t, expected)
    cases = [
        ("anagram", "nagaram", True),   # LeetCode example 1
        ("rat", "car", False),          # example 2
        ("a", "a", True),               # single character
        ("a", "b", False),              # single character, different
        ("ab", "a", False),             # different lengths
        ("aab", "abb", False),          # same length, different counts
        ("listen", "silent", True),
    ]

    for name, fn in approaches:
        for s, t, expected in cases:
            result = fn(s, t)
            assert result == expected, (
                f"{name} failed on s={s!r}, t={t!r}: got {result}, expected {expected}"
            )
        print(f"{name:<12} passed {len(cases)} cases")


if __name__ == "__main__":
    run_tests()
