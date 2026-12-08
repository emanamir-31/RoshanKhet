// Explicitly mocked UI tests; no backend or Firebase requests.
import React from 'react';
import {beforeEach, expect, it, vi} from 'vitest';
import {render, screen, fireEvent, waitFor} from '@testing-library/react';
import DiseaseDetection from '../src/pages/DiseaseDetection';

const mocks = vi.hoisted(() => ({diseaseApi: {getScans: vi.fn(), getDiseases: vi.fn()}}));
vi.mock('../src/api', () => mocks);
beforeEach(() => vi.resetAllMocks());

it('displays the API image_valid field for a classified scan', async () => {
  mocks.diseaseApi.getScans.mockResolvedValue({results: [{public_id: 'scan-1',
    predicted_disease: 'Yellow Rust', crop_detected: 'Wheat', image_valid: true,
    inference_status: 'CLASSIFIED', confidence: '0.7694', severity: 'MODERATE'}]});
  render(<DiseaseDetection />);
  expect(await screen.findByText('Yellow Rust')).toBeInTheDocument();
  expect(screen.getByText('Valid Image')).toBeInTheDocument();
});

it('keeps uncertain scans unclassified without inventing healthy or low-risk labels', async () => {
  mocks.diseaseApi.getScans.mockResolvedValue({results: [{public_id: 'scan-2',
    image_valid: true, inference_status: 'UNCLASSIFIED', confidence: null,
    rejection_reason: 'Wheat verification is unavailable.'}]});
  render(<DiseaseDetection />);
  expect(await screen.findByText('Not classified')).toBeInTheDocument();
  expect(screen.getByText('Uncertain')).toBeInTheDocument();
  expect(screen.getByText('Not assessed')).toBeInTheDocument();
  expect(screen.queryByText('Healthy / Clean')).not.toBeInTheDocument();
  expect(screen.queryByText('Low Risk')).not.toBeInTheDocument();
});

it('loads remaining API pages so older saved camera scans are not hidden', async () => {
  mocks.diseaseApi.getScans
    .mockResolvedValueOnce({next: 'page2', results: [{public_id: 'new', predicted_disease: 'Yellow Rust', inference_status: 'CLASSIFIED', image_valid: true}]})
    .mockResolvedValueOnce({next: null, results: [{public_id: 'old', predicted_disease: 'Smut', capture_source: 'CAMERA', inference_status: 'CLASSIFIED', image_valid: true}]});
  render(<DiseaseDetection />);
  expect(await screen.findByText('Smut')).toBeInTheDocument();
  expect(mocks.diseaseApi.getScans).toHaveBeenNthCalledWith(2, {page: 2, page_size: 100});
});

it('refreshes on returning to admin so a new mobile scan appears', async () => {
  mocks.diseaseApi.getScans.mockResolvedValueOnce({results: []}).mockResolvedValue({results: [{public_id: 'camera-new', predicted_disease: 'Brown Rust', capture_source: 'CAMERA', inference_status: 'CLASSIFIED', image_valid: true}]});
  render(<DiseaseDetection />);
  await waitFor(() => expect(mocks.diseaseApi.getScans).toHaveBeenCalledTimes(1));
  fireEvent.focus(window);
  expect(await screen.findByText('Brown Rust')).toBeInTheDocument();
});

it.each([['ANALYSIS_PROCESSING', 'Analysis pending'], ['ANALYSIS_FAILED', 'Analysis failed']])('keeps retained %s uploads visible without calling them non-wheat', async (code, label) => {
  mocks.diseaseApi.getScans.mockResolvedValue({results: [{public_id: 'retained', image_valid: false, inference_status: 'UNCLASSIFIED', rejection_code: code, rejection_reason: 'Photo saved.'}]});
  render(<DiseaseDetection />);
  expect(await screen.findByText(label)).toBeInTheDocument();
  expect(screen.queryByText('Invalid image')).not.toBeInTheDocument();
});
