#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2021-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT
set -e -o pipefail

stdout=$2

jobs=${TARGET}/jobs.txt
for i in A B C D E F G H I J; do
    echo "echo -n ${i}" >> "${jobs}"
done
msg=$("${LOCAL}/help/parallel.sh" "${jobs}")
echo "${msg}" >> "${stdout}"
test "${#msg}" = '10'
echo "👍🏻 Correctly ran parallel"

jobs=${TARGET}/jobs-2.txt
q=0
while [[ q -lt 1000 ]]; do
    q=$(( q + 1 ))
    echo 'printf ""' >> "${jobs}"
done
test "$("${LOCAL}/help/parallel.sh" "${jobs}")" = ''
echo "👍🏻 Correctly ran parallel with large input"

# A low inherited soft limit must not restrict GNU parallel's job capacity.
# Request a fixed number of workers regardless of the host CPU count.
bin=${TARGET}/parallel-bin
mkdir -p "${bin}"
printf '#!/usr/bin/env bash\necho 80\n' > "${bin}/nproc"
chmod +x "${bin}/nproc"
jobs=${TARGET}/jobs-low-limit.txt
for i in {1..80}; do
    echo "true ${i}" >> "${jobs}"
done
(
    ulimit -Sn 64
    PATH="${bin}:${PATH}" "${LOCAL}/help/parallel.sh" "${jobs}"
) 2> "${TARGET}/parallel-low-limit.stderr"
if grep -q 'file handles' "${TARGET}/parallel-low-limit.stderr"; then
    cat "${TARGET}/parallel-low-limit.stderr"
    exit 1
fi
echo "👍🏻 Raised the inherited open-file soft limit"

{
    candidates=${TARGET}/python-batch-candidates.txt
    list=${TARGET}/python-batch-list.txt
    : > "${list}"
    ok_java=${TARGET}/batch-ok.java
    echo "class BatchOk {}" > "${ok_java}"
    cp "${ok_java}" "${ok_java}.expected"
    printf '%s\n' "${ok_java}" > "${candidates}"
    "${LOCAL}/help/parallel.sh" --python-batch 500 \
        "${LOCAL}/filters/delete-wrong-encoding.py" "${list}" "${candidates}"
    test -e "${list}"
    test ! -s "${list}"
    cmp -s "${ok_java}" "${ok_java}.expected"
} > "${stdout}" 2>&1
echo "👍🏻 Python batch mode keeps a single valid file"

{
    candidates=${TARGET}/python-batch-one-bad.txt
    list=${TARGET}/python-batch-one-bad-list.txt
    : > "${list}"
    bad_temp=${TARGET}/batch-one-bad.java.temp
    echo "interface Foo {}" > "${bad_temp}"
    bad_java=${TARGET}/batch-one-bad.java
    iconv -f ASCII -t UTF-16 "${bad_temp}" > "${bad_java}"
    printf '%s\n' "${bad_java}" > "${candidates}"
    "${LOCAL}/help/parallel.sh" --python-batch 500 \
        "${LOCAL}/filters/delete-wrong-encoding.py" "${list}" "${candidates}"
    test -e "${list}"
    test ! -e "${bad_java}"
    grep -F "${bad_java}" "${list}"
} > "${stdout}" 2>&1
echo "👍🏻 Python batch mode deletes a single badly encoded file"

{
    spaced_script_dir="${TARGET}/script dir with spaces"
    spaced_list_dir="${TARGET}/list dir with spaces"
    mkdir -p "${spaced_script_dir}" "${spaced_list_dir}"
    cp "${LOCAL}/filters/delete-wrong-encoding.py" "${spaced_script_dir}/delete-wrong-encoding.py"
    candidates="${spaced_list_dir}/candidates.txt"
    list="${spaced_list_dir}/deleted list.txt"
    : > "${list}"
    bad_temp="${spaced_list_dir}/spaced bad.java.temp"
    echo "interface Spaced {}" > "${bad_temp}"
    bad_java="${spaced_list_dir}/spaced bad.java"
    iconv -f ASCII -t UTF-16 "${bad_temp}" > "${bad_java}"
    printf '%s\n' "${bad_java}" > "${candidates}"
    "${LOCAL}/help/parallel.sh" --python-batch 500 \
        "${spaced_script_dir}/delete-wrong-encoding.py" "${list}" "${candidates}"
    test ! -e "${bad_java}"
    grep -F "${bad_java}" "${list}"
} > "${stdout}" 2>&1
echo "👍🏻 Python batch mode preserves spaces in script, list, and candidate paths"
