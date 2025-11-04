#!/bin/bash

if [[ -z "$1" ]]; then
    echo "Usage: $0 SUBID"
    exit 1
fi

subid="$1"

datadir="/teamspace/studios/this_studio/ADNI_local"
outdir="/teamspace/studios/this_studio/ADNI_fmriprep/output"
workdir="/teamspace/studios/this_studio/ADNI_fmriprep/workdir/${subid}"
logdir="/teamspace/studios/this_studio/ADNI_fmriprep/logs"
fs_license=$(readlink -f /teamspace/studios/this_studio/ADNI_fmriprep/license.txt)

fsavgdir=$(readlink -f "$(dirname "$0")/resources/fsaverage")

mkdir -p "$outdir" 2>/dev/null
mkdir -p "$workdir" 2>/dev/null
mkdir -p "$logdir" 2>/dev/null

docker run --rm \
    --name "$subid" \
    -v "${datadir}:/data:ro" \
    -v "${outdir}:/out" \
    -v "${fsavgdir}:/out/sourcedata/freesurfer/fsaverage:ro" \
    -v "${workdir}:/work" \
    -v "${fs_license}:/opt/freesurfer/license.txt:ro" \
    nipreps/fmriprep:25.2.3 \
    /data /out participant \
    --participant-label "$subid" \
    --fs-license-file /opt/freesurfer/license.txt \
    --work-dir /work \
    --output-spaces T1w MNI152NLin6Asym:res-2 \
    --ignore fieldmaps slicetiming sbref t2w fmap-jacobian \
    --cifti-output 91k \
    --skip-bids-validation \
    --omp-nthreads 2 --nthreads 2 --mem_mb 40000 \
    --subject-anatomical-reference sessionwise \
    --stop-on-first-crash \
    2>&1 | tee -a "${logdir}/${subid}.log"